/*
 * Copyright (c) 2023 European Commission
 *
 * Licensed under the EUPL, Version 1.2 or - as soon they will be approved by the European
 * Commission - subsequent versions of the EUPL (the "Licence"); You may not use this work
 * except in compliance with the Licence.
 *
 * You may obtain a copy of the Licence at:
 * https://joinup.ec.europa.eu/software/page/eupl
 *
 * Unless required by applicable law or agreed to in writing, software distributed under
 * the Licence is distributed on an "AS IS" basis, WITHOUT WARRANTIES OR CONDITIONS OF
 * ANY KIND, either express or implied. See the Licence for the specific language
 * governing permissions and limitations under the Licence.
 */
import Foundation

extension AuthorizationRequest {
    // Standard encoding - this restores the original Codable behavior
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(responseType, forKey: .responseType)
        try container.encodeIfPresent(clientId, forKey: .clientId)
        try container.encodeIfPresent(redirectUri, forKey: .redirectUri)
        try container.encodeIfPresent(scope, forKey: .scope)
        try container.encodeIfPresent(credentialConfigurationIds, forKey: .credentialConfigurationIds)
        try container.encodeIfPresent(state, forKey: .state)
        try container.encodeIfPresent(responseMode, forKey: .responseMode)
        try container.encodeIfPresent(codeChallenge, forKey: .codeChallenge)
        try container.encodeIfPresent(codeChallengeMethod, forKey: .codeChallengeMethod)
        try container.encodeIfPresent(authorizationDetails, forKey: .authorizationDetails)
        try container.encodeIfPresent(resource, forKey: .resource)
        try container.encodeIfPresent(includeGrantedScopes, forKey: .includeGrantedScopes)
        try container.encodeIfPresent(requestUri, forKey: .requestUri)
        try container.encodeIfPresent(request, forKey: .request)
        try container.encodeIfPresent(prompt, forKey: .prompt)
        try container.encodeIfPresent(dpopJkt, forKey: .dpopJkt)
        try container.encodeIfPresent(trustChain, forKey: .trustChain)
        try container.encodeIfPresent(issuerState, forKey: .issuerState)
    }
}

