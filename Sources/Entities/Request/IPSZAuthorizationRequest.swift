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
import JOSESwift
import nobid_core

/// Specialized authorization request for IPSZ flow that uses JWT encoding
/// This is a clone of AuthorizationRequest with additional JWT encoding capabilities
public struct IPSZAuthorizationRequest: Codable {
    public let responseType: String?
    public let clientId: String?
    public let redirectUri: String?
    public let scope: String?
    public let credentialConfigurationIds: [AuthorizationDetail]?
    public let state: String?
    public let responseMode: String?
    public let codeChallenge: String?
    public let codeChallengeMethod: String?
    public let authorizationDetails: String?
    public let resource: String?
    public let includeGrantedScopes: String?
    public let requestUri: String?
    public let request: String?
    public let prompt: String?
    public let dpopJkt: String?
    public let trustChain: String?
    public let issuerState: String?
    
    private let signerService: NobidSignerService?
    
    enum CodingKeys: String, CodingKey {
        case responseType = "response_type"
        case clientId = "client_id"
        case redirectUri = "redirect_uri"
        case scope
        case credentialConfigurationIds = "credential_configuration_ids"
        case state
        case responseMode = "response_mode"
        case codeChallenge = "code_challenge"
        case codeChallengeMethod = "code_challenge_method"
        case authorizationDetails = "authorization_details"
        case resource
        case includeGrantedScopes = "include_granted_scopes"
        case requestUri = "request_uri"
        case request
        case prompt
        case dpopJkt = "dpop_jkt"
        case trustChain = "trust_chain"
        case issuerState = "issuer_state"
    }
    
    public init(
        responseType: String? = nil,
        clientId: String? = nil,
        redirectUri: String? = nil,
        scope: String? = nil,
        credentialConfigurationIds: [AuthorizationDetail]? = nil,
        state: String? = nil,
        responseMode: String? = nil,
        codeChallenge: String? = nil,
        codeChallengeMethod: String? = nil,
        authorizationDetails: String? = nil,
        resource: String? = nil,
        includeGrantedScopes: String? = nil,
        requestUri: String? = nil,
        request: String? = nil,
        prompt: String? = nil,
        dpopJkt: String? = nil,
        trustChain: String? = nil,
        issuerState: String? = nil,
        signerService: NobidSignerService
    ) {
        self.responseType = responseType
        self.clientId = clientId
        self.redirectUri = redirectUri
        self.scope = scope
        self.credentialConfigurationIds = credentialConfigurationIds
        self.state = state
        self.responseMode = responseMode
        self.codeChallenge = codeChallenge
        self.codeChallengeMethod = codeChallengeMethod
        self.authorizationDetails = authorizationDetails
        self.resource = resource
        self.includeGrantedScopes = includeGrantedScopes
        self.requestUri = requestUri
        self.request = request
        self.prompt = prompt
        self.dpopJkt = dpopJkt
        self.trustChain = trustChain
        self.issuerState = issuerState
        self.signerService = signerService
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        self.responseType = try container.decodeIfPresent(String.self, forKey: .responseType)
        self.clientId = try container.decodeIfPresent(String.self, forKey: .clientId)
        self.redirectUri = try container.decodeIfPresent(String.self, forKey: .redirectUri)
        self.scope = try container.decodeIfPresent(String.self, forKey: .scope)
        self.credentialConfigurationIds = try container.decodeIfPresent([AuthorizationDetail].self, forKey: .credentialConfigurationIds)
        self.state = try container.decodeIfPresent(String.self, forKey: .state)
        self.responseMode = try container.decodeIfPresent(String.self, forKey: .responseMode)
        self.codeChallenge = try container.decodeIfPresent(String.self, forKey: .codeChallenge)
        self.codeChallengeMethod = try container.decodeIfPresent(String.self, forKey: .codeChallengeMethod)
        self.authorizationDetails = try container.decodeIfPresent(String.self, forKey: .authorizationDetails)
        self.resource = try container.decodeIfPresent(String.self, forKey: .resource)
        self.includeGrantedScopes = try container.decodeIfPresent(String.self, forKey: .includeGrantedScopes)
        self.requestUri = try container.decodeIfPresent(String.self, forKey: .requestUri)
        self.request = try container.decodeIfPresent(String.self, forKey: .request)
        self.prompt = try container.decodeIfPresent(String.self, forKey: .prompt)
        self.dpopJkt = try container.decodeIfPresent(String.self, forKey: .dpopJkt)
        self.trustChain = try container.decodeIfPresent(String.self, forKey: .trustChain)
        self.issuerState = try container.decodeIfPresent(String.self, forKey: .issuerState)
        self.signerService = nil
    }
    
    public func encode(to encoder: Encoder) throws {
        NobidLogger.taskSucceed("[IPSZ] IPSZAuthorizationRequest.encode: Encoding as JWT for IPSZ flow")
        
        var requestValue: String? = nil
        if let signerService {
            requestValue = try signerService.createJWS(payloadDict: instanceVariablesAsDictionary).compactSerializedString
        }
        else {
            NobidLogger.error("[IPSZ] IPSZAuthorizationRequest.encode: No signerService provided, cannot create JWT")
        }
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(clientId, forKey: .clientId)
        try container.encodeIfPresent(requestValue, forKey: .request)
    }
    
    /// Convert instance variables to dictionary for JWT payload
    private var instanceVariablesAsDictionary: [String: Any] {
        var dict = [String: Any]()
        if let responseType { dict["response_type"] = responseType }
        if let clientId { dict["client_id"] = clientId }
        if let redirectUri { dict["redirect_uri"] = redirectUri }
        if let scope { dict["scope"] = scope }
        if let credentialConfigurationIds { dict["credential_configuration_ids"] = credentialConfigurationIds }
        if let state { dict["state"] = state }
        if let responseMode { dict["response_mode"] = responseMode }
        if let codeChallenge { dict["code_challenge"] = codeChallenge }
        if let codeChallengeMethod { dict["code_challenge_method"] = codeChallengeMethod }
        if let authorizationDetails { dict["authorization_details"] = authorizationDetails }
        if let resource { dict["resource"] = resource }
        if let includeGrantedScopes { dict["include_granted_scopes"] = includeGrantedScopes }
        if let requestUri { dict["request_uri"] = requestUri }
        if let request { dict["request"] = request }
        if let prompt { dict["prompt"] = prompt }
        if let dpopJkt { dict["dpop_jkt"] = dpopJkt }
        if let trustChain { dict["trust_chain"] = trustChain }
        if let issuerState { dict["issuer_state"] = issuerState }
        
        return dict
    }
}

