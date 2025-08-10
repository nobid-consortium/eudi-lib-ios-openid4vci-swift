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
import JOSESwift
import nobid_core

public struct CredentialIssuerMetadata: Decodable, Equatable {
  public let credentialIssuerIdentifier: CredentialIssuerId
  public let authorizationServers: [URL]?
  public let credentialEndpoint: CredentialIssuerEndpoint
  public let deferredCredentialEndpoint: CredentialIssuerEndpoint?
  public let notificationEndpoint: CredentialIssuerEndpoint?
  public let credentialResponseEncryption: CredentialResponseEncryption
  public let credentialsSupported: [CredentialConfigurationIdentifier: CredentialSupported]
  public let credentialIdentifiersSupported: Bool?
  public let signedMetadata: String?
  public let display: [Display]
  public let batchCredentialIssuance: BatchCredentialIssuance?
  
  public enum CodingKeys: String, CodingKey {
    case credentialIssuerIdentifier = "credential_issuer"
    case authorizationServers = "authorization_servers"
    case credentialEndpoint = "credential_endpoint"
    case deferredCredentialEndpoint = "deferred_credential_endpoint"
    case notificationEndpoint = "notification_endpoint"
    case credentialResponseEncryptionAlgorithmsSupported = "credential_response_encryption_alg_values_supported"
    case credentialResponseEncryptionMethodsSupported = "credential_response_encryption_enc_values_supported"
    case requireCredentialResponseEncryption = "require_credential_response_encryption"
    case credentialConfigurationsSupported = "credential_configurations_supported"
    case display = "display"
    case credentialResponseEncryption = "credential_response_encryption"
    case signedMetadata = "signed_metadata"
    case credentialIdentifiersSupported = "credential_identifiers_supported"
    case batchCredentialIssuance = "batch_credential_issuance"
  }
  
  public init(
    credentialIssuerIdentifier: CredentialIssuerId,
    authorizationServers: [URL],
    credentialEndpoint: CredentialIssuerEndpoint,
    deferredCredentialEndpoint: CredentialIssuerEndpoint?,
    notificationEndpoint: CredentialIssuerEndpoint?,
    credentialResponseEncryption: CredentialResponseEncryption = .notRequired,
    credentialConfigurationsSupported: [CredentialConfigurationIdentifier: CredentialSupported],
    signedMetadata: String?,
    display: [Display]?,
    credentialIdentifiersSupported: Bool? = nil,
    batchCredentialIssuance: BatchCredentialIssuance? = nil
  ) {
    self.credentialIssuerIdentifier = credentialIssuerIdentifier
    self.authorizationServers = authorizationServers
    
    self.credentialEndpoint = credentialEndpoint
    self.deferredCredentialEndpoint = deferredCredentialEndpoint
    self.notificationEndpoint = notificationEndpoint
    
    self.credentialResponseEncryption = credentialResponseEncryption
    self.credentialsSupported = credentialConfigurationsSupported
    
    self.signedMetadata = signedMetadata
    self.display = display ?? []
    
    self.credentialIdentifiersSupported = credentialIdentifiersSupported
    self.batchCredentialIssuance = batchCredentialIssuance
  }
  
  public init(deferredCredentialEndpoint: CredentialIssuerEndpoint?) throws {
    try self.init(
      credentialIssuerIdentifier: .init(Constants.url),
      authorizationServers: [],
      credentialEndpoint: .init(string: Constants.url),
      deferredCredentialEndpoint: deferredCredentialEndpoint,
      notificationEndpoint: nil,
      credentialConfigurationsSupported: [:],
      signedMetadata: nil,
      display: nil
    )
  }
    
  // Implement a custom init(from decoder:) method to handle decoding.
  public init(from decoder: Decoder) throws {
      NobidLogger.debug("CredentialIssuerMetadata.decode: 1")
    let container = try decoder.container(keyedBy: CodingKeys.self)
      NobidLogger.debug("CredentialIssuerMetadata.decode: 2")

    // Decode each property as necessary, handling optionals and conversions.
    credentialIssuerIdentifier = try container.decode(CredentialIssuerId.self, forKey: .credentialIssuerIdentifier)
      NobidLogger.debug("CredentialIssuerMetadata.decode: 3: credentialIssuerIdentifier=\(credentialIssuerIdentifier)")

    let servers = try? container.decode([URL].self, forKey: .authorizationServers)
      NobidLogger.debug("CredentialIssuerMetadata.decode: 4: servers.count=\(servers?.count ?? 0)")
    authorizationServers = servers ?? [credentialIssuerIdentifier.url]
      NobidLogger.debug("CredentialIssuerMetadata.decode: 5: authorizationServers.count=\(authorizationServers?.count)")

    credentialEndpoint = try container.decode(CredentialIssuerEndpoint.self, forKey: .credentialEndpoint)
      NobidLogger.debug("CredentialIssuerMetadata.decode: 6: credentialEndpoint=\(credentialEndpoint)")
    deferredCredentialEndpoint = try container.decodeIfPresent(CredentialIssuerEndpoint.self, forKey: .deferredCredentialEndpoint)
      NobidLogger.debug("CredentialIssuerMetadata.decode: 7: deferredCredentialEndpoint=\(deferredCredentialEndpoint)")
    notificationEndpoint = try container.decodeIfPresent(CredentialIssuerEndpoint.self, forKey: .notificationEndpoint)
      NobidLogger.debug("CredentialIssuerMetadata.decode: 8: notificationEndpoint=\(notificationEndpoint)")

    credentialResponseEncryption = (try? container.decode(CredentialResponseEncryption.self, forKey: .credentialResponseEncryption)) ?? .notRequired
      NobidLogger.debug("CredentialIssuerMetadata.decode: 9: credentialResponseEncryption=\(credentialResponseEncryption)")

    let json = try container.decodeIfPresent(JSON.self, forKey: .credentialConfigurationsSupported) ?? []
      NobidLogger.debug("CredentialIssuerMetadata.decode: 10: credentialConfigurationsSupported=\(json.dictionary?.keys.joined(separator: ";") ?? "")")
    var mapIdentifierCredential: [CredentialConfigurationIdentifier: CredentialSupported] = [:]
    for (key, value): (String, JSON) in json {
        NobidLogger.debug("CredentialIssuerMetadata.decode: 11: key=\(key)")
      if let dictionary = value.dictionary,
         let credJson = JSON(rawValue: dictionary) {
        
          NobidLogger.debug("CredentialIssuerMetadata.decode: 12")
        let credentialIdentifier: CredentialConfigurationIdentifier = try .init(value: key)
          NobidLogger.debug("CredentialIssuerMetadata.decode: 13: credentialIdentifier=\(credentialIdentifier)")
        guard let format = credJson["format"].string else {
            NobidLogger.error("CredentialIssuerMetadata.decode: 14: Profile format not found")
          throw ValidationError.error(reason: "Profile format not found")
        }
        
          NobidLogger.debug("CredentialIssuerMetadata.decode: 15")
        switch format {
        case MsoMdocFormat.FORMAT:
            NobidLogger.debug("CredentialIssuerMetadata.decode: 16: MsoMdocFormat")
          let profile = try MsoMdocFormat.CredentialConfiguration(json: credJson)
            NobidLogger.debug("CredentialIssuerMetadata.decode: 17")
          mapIdentifierCredential[credentialIdentifier] = .msoMdoc(profile)
            NobidLogger.debug("CredentialIssuerMetadata.decode: 18")
        case W3CSignedJwtFormat.FORMAT:
          let profile = try W3CSignedJwtFormat.CredentialConfiguration(json: credJson)
          mapIdentifierCredential[credentialIdentifier] = .w3CSignedJwt(profile)
        case SdJwtVcFormat.FORMAT:
            NobidLogger.debug("CredentialIssuerMetadata.decode: 19: SdJwtVcFormat")
          let profile = try SdJwtVcFormat.CredentialConfiguration(json: credJson)
            NobidLogger.debug("CredentialIssuerMetadata.decode: 20")
          mapIdentifierCredential[credentialIdentifier] = .sdJwtVc(profile)
            NobidLogger.debug("CredentialIssuerMetadata.decode: 21")
        case W3CJsonLdSignedJwtFormat.FORMAT:
          let profile = try W3CJsonLdSignedJwtFormat.CredentialConfiguration(json: credJson)
          mapIdentifierCredential[credentialIdentifier] = .w3CJsonLdSignedJwt(profile)
        case W3CJsonLdDataIntegrityFormat.FORMAT:
          let profile = try W3CJsonLdDataIntegrityFormat.CredentialConfiguration(json: credJson)
          mapIdentifierCredential[credentialIdentifier] = .w3CJsonLdDataIntegrity(profile)
        default:
            NobidLogger.error("CredentialIssuerMetadata.decode: Unknow credential format: format=\(format)")
            throw ValidationError.error(reason: "Unknow credential format")
        }
      }
    }
    
    credentialsSupported = mapIdentifierCredential
      NobidLogger.debug("CredentialIssuerMetadata.decode: 22: credentialsSupported=\(credentialsSupported.keys.map{$0.value}.joined(separator: ";"))")

    display = try container.decodeIfPresent([Display].self, forKey: .display) ?? []
      NobidLogger.debug("CredentialIssuerMetadata.decode: 23: display=\(display.count)")

    signedMetadata = try? container.decodeIfPresent(String.self, forKey: .signedMetadata)
      NobidLogger.debug("CredentialIssuerMetadata.decode: 24: signedMetadata=\(signedMetadata ?? "")")

    credentialIdentifiersSupported = try? container.decodeIfPresent(Bool.self, forKey: .credentialIdentifiersSupported) ?? false
      NobidLogger.debug("CredentialIssuerMetadata.decode: 25: credentialIdentifiersSupported=\(credentialIdentifiersSupported)")

    batchCredentialIssuance = try? container.decodeIfPresent(BatchCredentialIssuance.self, forKey: .batchCredentialIssuance)
      NobidLogger.success("CredentialIssuerMetadata.decode: 26: batchCredentialIssuance.batchSize=\(batchCredentialIssuance?.batchSize)")
  }
  
  public static func == (lhs: CredentialIssuerMetadata, rhs: CredentialIssuerMetadata) -> Bool {
    lhs.credentialIssuerIdentifier == rhs.credentialIssuerIdentifier
  }
}
