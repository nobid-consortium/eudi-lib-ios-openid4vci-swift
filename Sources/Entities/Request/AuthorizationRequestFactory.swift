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

/// Protocol for authorization requests that can be encoded
public protocol AuthorizationRequestType: Codable {
}

/// Extension to make AuthorizationRequest conform to the protocol
extension AuthorizationRequest: AuthorizationRequestType {}

/// Extension to make IPSZAuthorizationRequest conform to the protocol  
extension IPSZAuthorizationRequest: AuthorizationRequestType {}

/// Factory for creating appropriate authorization request types based on flow configuration
public struct AuthorizationRequestFactory {
    
    /// Creates appropriate authorization request type based on IPSZ flow configuration
    public static func create(
        isIPSZflow: Bool,
        signerService: NobidSignerService,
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
        issuerState: String? = nil
    ) -> any AuthorizationRequestType {
        
        NobidLogger.debug("[IPSZ] AuthorizationRequestFactory.create: isIPSZflow=\(isIPSZflow);")
        
        if isIPSZflow {
            NobidLogger.taskSucceed("[IPSZ] AuthorizationRequestFactory.create: Creating IPSZAuthorizationRequest")
            return IPSZAuthorizationRequest(
                responseType: responseType,
                clientId: clientId,
                redirectUri: redirectUri,
                scope: scope,
                credentialConfigurationIds: credentialConfigurationIds,
                state: state,
                responseMode: responseMode,
                codeChallenge: codeChallenge,
                codeChallengeMethod: codeChallengeMethod,
                authorizationDetails: authorizationDetails,
                resource: resource,
                includeGrantedScopes: includeGrantedScopes,
                requestUri: requestUri,
                request: request,
                prompt: prompt,
                dpopJkt: dpopJkt,
                trustChain: trustChain,
                issuerState: issuerState,
                signerService: signerService
            )
        } else {
            NobidLogger.taskSucceed("[IPSZ] AuthorizationRequestFactory.create: Creating standard AuthorizationRequest") 
            return AuthorizationRequest(
                responseType: responseType,
                clientId: clientId,
                redirectUri: redirectUri,
                scope: scope,
                credentialConfigurationIds: credentialConfigurationIds,
                state: state,
                responseMode: responseMode,
                codeChallenge: codeChallenge,
                codeChallengeMethod: codeChallengeMethod,
                authorizationDetails: authorizationDetails,
                resource: resource,
                includeGrantedScopes: includeGrantedScopes,
                requestUri: requestUri,
                request: request,
                prompt: prompt,
                dpopJkt: dpopJkt,
                trustChain: trustChain,
                issuerState: issuerState
            )
        }
    }
}
