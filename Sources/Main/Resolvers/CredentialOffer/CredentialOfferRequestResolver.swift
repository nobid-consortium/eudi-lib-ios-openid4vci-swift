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
import SwiftyJSON
import nobid_core

public protocol CredentialOfferRequestResolverType {
  /// The input type for resolving a type.
  associatedtype InputType

  /// The output type for resolved type. Must be Codable and Equatable.
  associatedtype OutputType: Codable, Equatable
  
  /// The fetch type for resolved type. Must be Codable and Equatable.
  associatedtype FetchType: Codable, Equatable

  /// The error type for resolving type. Must conform to the Error protocol.
  associatedtype ErrorType: Error

  /// Resolves type asynchronously.
  ///
  /// - Parameters:
  ///   - fetcher: The fetcher object responsible for fetching data.
  ///   - source: The input source for resolving data.
  /// - Returns: An asynchronous result containing the resolved data or an error.
  func resolve(
    fetcher: Fetcher<FetchType>,
    source: InputType?
  ) async -> Result<OutputType?, ErrorType>
}

public actor CredentialOfferRequestResolver {
  
  private let fetcher: Fetcher<CredentialOfferRequestObject>
  private let credentialIssuerMetadataResolver: CredentialIssuerMetadataResolver
  private let authorizationServerMetadataResolver: AuthorizationServerMetadataResolver
  
  /// Initializes an instance of YourClass.
  ///
  /// - Parameters:
  ///   - credentialIssuerMetadataResolver: An object responsible for resolving credential issuer metadata.
  ///   - authorizationServerMetadataResolver: An object responsible for resolving authorization server metadata.
  public init(
    fetcher: Fetcher<CredentialOfferRequestObject> = Fetcher(),
    credentialIssuerMetadataResolver: CredentialIssuerMetadataResolver = CredentialIssuerMetadataResolver(),
    authorizationServerMetadataResolver: AuthorizationServerMetadataResolver = AuthorizationServerMetadataResolver()
  ) {
    self.fetcher = fetcher
    self.credentialIssuerMetadataResolver = credentialIssuerMetadataResolver
    self.authorizationServerMetadataResolver = authorizationServerMetadataResolver
  }
  
  /// Resolves client metadata asynchronously.
  ///
  /// - Parameters:
  ///   - fetcher: The fetcher object responsible for fetching metadata. Default value is Fetcher<ClientMetaData>().
  ///   - source: The input source for resolving metadata.
  /// - Returns: An asynchronous result containing the resolved metadata or an error of type ResolvingError.
  public func resolve(
    source: CredentialOfferRequest?
  ) async -> Result<CredentialOffer, Error> {
    guard let source = source else { return .failure(ValidationError.error(reason: "Invalid source")) }
    do {
      switch source {
      case .passByValue(let value):
        // <NOBID> passed by value
        NobidLogger.taskSucceed("case: Credential Offer request: passed by VALUE identified.")
        NobidLogger.dump("VCI: Credential Offer request: passed by VALUE: value=\(value)")
        guard
          let credentialOfferRequestObject: CredentialOfferRequestObject = .init(jsonString: value)
        else {
          return .failure(ValidationError.error(reason: "Unable to parse credential offer request"))
        }
          NobidLogger.success("Step: VCI: Credential Offer request: credentialOfferRequestObject created")

        let credentialIssuerId = try CredentialIssuerId(credentialOfferRequestObject.credentialIssuer)
          NobidLogger.success("Step: VCI: credentialIssuerMetadata: credentialIssuerId=\(credentialIssuerId)")
        guard let credentialIssuerMetadata = try? await credentialIssuerMetadataResolver.resolve(source: .credentialIssuer(credentialIssuerId)).get() else {
          return .failure(ValidationError.error(reason: "Invalid credential metadata"))
        }
          NobidLogger.success("Step: VCI: credentialIssuerMetadata download DONE")

        guard let authorizationServer = credentialIssuerMetadata.authorizationServers?.first,
              let authorizationServerMetadata = try? await authorizationServerMetadataResolver.resolve(url: authorizationServer).get() else {
          return .failure(ValidationError.error(reason: "Invalid authorization metadata"))
        }
          NobidLogger.success("Step: VCI: authorizationServers Metadata download DONE")

        let domain = try toDomain(
          credentialOfferRequestObject: credentialOfferRequestObject,
          credentialIssuerMetadata: credentialIssuerMetadata,
          authorizationServerMetadata: authorizationServerMetadata
        )
          NobidLogger.success("Step: VCI: Credential Offer request: domain (CredentialOffer) creation DONE: domain=See [NOBID-DUMP]")
          NobidLogger.dump("VCI: Credential Offer request: domain (CredentialOffer) creation DONE: domain=\(domain)")
          NobidLogger.success("Step: VCI: Credential Offer request FINISHED")
        return .success(domain)
        
      case .fetchByReference(let url):
        // <NOBID> passed by reference
        NobidLogger.taskSucceed("case: Credential Offer request: passed by REFERENCE identified.")
        NobidLogger.debug("Step: VCI: Credential Offer request: passed by REF: credential_offer_uri=\(url)")
        let result = await fetcher.fetch(url: url)
        NobidLogger.debug("Step: VCI: Credential Offer request: fetched")
        let credentialOfferRequestObject = try? result.get()
        NobidLogger.success("Step: VCI: Credential Offer request: credentialOfferRequestObject created")
        if let credentialOfferRequestObject = credentialOfferRequestObject {
          NobidLogger.debug("Step: VCI: Credential Offer request: get credentialIssuerId started: url=\(credentialOfferRequestObject.credentialIssuer)")
          let credentialIssuerId = try CredentialIssuerId(credentialOfferRequestObject.credentialIssuer)
          NobidLogger.success("Step: VCI: Credential Offer request: credentialIssuerId=\(credentialIssuerId)")
          NobidLogger.debug("Step: VCI: credentialIssuerMetadata download STARTED")
          guard let credentialIssuerMetadata = try? await credentialIssuerMetadataResolver.resolve(source: .credentialIssuer(credentialIssuerId)).get() else {
            NobidLogger.error("Step: VCI: credentialIssuerMetadata download FAILED: Invalid credential metadata")
            return .failure(ValidationError.error(reason: "Invalid credential metadata"))
          }
          NobidLogger.success("Step: VCI: credentialIssuerMetadata download DONE: credentialIssuerMetadata=See [NOBID-DUMP]")
          NobidLogger.dump("VCI: credentialIssuerMetadata download DONE: credentialIssuerMetadata=\(credentialIssuerMetadata)")

          NobidLogger.debug("Step: VCI: authorizationServerMetadata download STARTED: as.base.url=\(credentialIssuerMetadata.authorizationServers?.first?.absoluteString ?? "")")
          guard let authorizationServer = credentialIssuerMetadata.authorizationServers?.first,
                  let authorizationServerMetadata = try? await authorizationServerMetadataResolver.resolve(url: authorizationServer).get() else {
            NobidLogger.error("Step: VCI: authorizationServerMetadata download FAILED: Invalid authorization metadata")
            return .failure(ValidationError.error(reason: "Invalid authorization metadata"))
          }
          NobidLogger.success("Step: VCI: authorizationServerMetadata download DONE: authorizationServerMetadata=See [NOBID-DUMP]")
          NobidLogger.dump("VCI: authorizationServerMetadata download DONE: authorizationServerMetadata=\(authorizationServerMetadata)")

          NobidLogger.debug("Step: VCI: Credential Offer request: domain (CredentialOffer) creation STARTED")
          let domain = try toDomain(
            credentialOfferRequestObject: credentialOfferRequestObject,
            credentialIssuerMetadata: credentialIssuerMetadata,
            authorizationServerMetadata: authorizationServerMetadata
          )
          NobidLogger.success("Step: VCI: Credential Offer request: domain (CredentialOffer) creation DONE: domain=See [NOBID-DUMP]")
          NobidLogger.dump("VCI: Credential Offer request: domain (CredentialOffer) creation DONE: domain=\(domain)")
          NobidLogger.success("Step: VCI: Credential Offer request DONE: credential_offer_uri=\(url)")
          return .success(domain)
        }
        // <NOBID> passed by reference FAILED
        NobidLogger.error("Step: VCI: Credential Offer request: FAILED: credential_offer_uri=\(url)")
        return .failure(ValidationError.error(reason: "Unable to fetch credential offer request by reference"))
      }
    } catch {
        NobidLogger.taskSucceed("Credential Offer request: FAILED: error=\(error)")
      NobidLogger.error("Step: VCI: Credential Offer request: FAILED; Error: \(error.localizedDescription)")
      return .failure(ValidationError.error(reason: error.localizedDescription))
    }
  }
  
  func toDomain(
    credentialOfferRequestObject: CredentialOfferRequestObject,
    credentialIssuerMetadata: CredentialIssuerMetadata?,
    authorizationServerMetadata: IdentityAndAccessManagementMetadata
  ) throws -> CredentialOffer {
    
    guard let credentialIssuerMetadata = credentialIssuerMetadata else {
      throw ValidationError.error(reason: "Invalid to fetch credential offer request by reference")
    }
    
    do {
      let credentialIssuerId = credentialIssuerMetadata.credentialIssuerIdentifier
      let credentialConfigurationIdentifiers: [CredentialConfigurationIdentifier] = credentialOfferRequestObject.credentialConfigurationIds.compactMap { try? CredentialConfigurationIdentifier(value: $0.stringValue) }
      let grants = try credentialOfferRequestObject.grants?.toDomain()
      return try .init(
        credentialIssuerIdentifier: credentialIssuerId,
        credentialIssuerMetadata: credentialIssuerMetadata,
        credentialConfigurationIdentifiers: credentialConfigurationIdentifiers,
        grants: grants,
        authorizationServerMetadata: authorizationServerMetadata
      )
    } catch {
      throw ValidationError.error(reason: error.localizedDescription)
    }
  }
}
