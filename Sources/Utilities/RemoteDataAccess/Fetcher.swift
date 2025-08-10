/*
 * Copyright (c) 2023 European Commission
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import Foundation
import nobid_core

public enum FetchError: LocalizedError {
  case invalidUrl
  case networkError(Error)
  case invalidResponse
  case decodingError(Error)
  case invalidStatusCode(URL, Int)

  /**
   Provides a localized description of the fetch error.

   - Returns: A string describing the fetch error.
   */
  public var errorDescription: String? {
    switch self {
    case .invalidUrl:
      return ".invalidUrl"
    case .networkError(let error):
      return ".networkError \(error.localizedDescription)"
    case .invalidResponse:
      return ".invalidResponse"
    case .decodingError(let error):
      return ".decodingError \(error.localizedDescription)"
    case .invalidStatusCode(let code, let url):
      return ".invalidStatusCode \(code) \(url)"
    }
  }
}

public protocol Fetching {
  var session: Networking { get set }

  associatedtype Element: Decodable

  /**
    Fetches data from the provided URL.

    - Parameters:
       - session: The URLSession to use for fetching the data.
       - url: The URL from which to fetch the data.

    - Returns: A `Result` type with the fetched data or an error.
   */
  func fetch(url: URL) async -> Result<Element, FetchError>
}

public struct Fetcher<Element: Decodable>: Fetching {

  private var sessionFactory: NobidNetworking = NobidNetworking()
  public var session: Networking

  /**
   Initializes a Fetcher instance.
   */
  public init(
    session: Networking = URLSession.shared
  ) {
      self.session = sessionFactory.createSession()
  }

  /**
   Fetches data from the provided URL.

   - Parameters:
      - url: The URL from which to fetch the data.

   - Returns: A Result type with the fetched data or an error.
   */
  public func fetch(url: URL) async -> Result<Element, FetchError> {
    do {
      let (data, response) = try await self.session.data(from: url)
      NobidLogger.logResponse(subject: "NETWORK-OID4VCI", url: url, data: data, response: response)

      let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
      if !statusCode.isWithinRange(HTTPStatusCode.ok...HTTPStatusCode.imUsed) {
        throw FetchError.invalidStatusCode(url, statusCode)
      }
      let object = try JSONDecoder().decode(Element.self, from: data)

      return .success(object)
    } catch let error as NSError {
      if error.domain == NSURLErrorDomain {
        NobidLogger.error("[NETWORK-OID4VCI] FAILED(1) Request URL: \(url);")
        return .failure(.networkError(error))
      } else {
        // <NOBID> invalid response format: Element.self
        NobidLogger.error("[NETWORK-OID4VCI] FAILED(2) INVALID RESPONSE FORMAT. For valid format, see class: \(Element.self); Request URL: \(url); error=\(error);")
        return .failure(.decodingError(error))
      }
    } catch {
      NobidLogger.error("[NETWORK-OID4VCI] FAILED(3) Request URL: \(url);")
      return .failure(.decodingError(error))
    }
  }

  public func fetchString(url: URL) async throws -> Result<String, FetchError> {
    do {
      let (data, response) = try await self.session.data(from: url)
      NobidLogger.logResponse(subject: "NETWORK-OID4VCI", url: url, data: data, response: response)

      let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
      if !statusCode.isWithinRange(HTTPStatusCode.ok...HTTPStatusCode.imUsed) {
        NobidLogger.error("[NETWORK-OID4VCI] FAILED(1): Invalid status code=\(statusCode); Request URL: \(url);")
        throw FetchError.invalidStatusCode(url, statusCode)
      }

      if let string = String(data: data, encoding: .utf8) {
        return .success(string)

      } else {

        let error = NSError(
          domain: "com.networking",
          code: 0,
          userInfo: [NSLocalizedDescriptionKey: "Failed to convert data to string"]
        )
        NobidLogger.error("FAILED(2): INVALID RESPONSE FORMAT. Response data can't be parsed as string; Request URL: \(url);")

        return .failure(.decodingError(error))
      }
    }
  }
}
