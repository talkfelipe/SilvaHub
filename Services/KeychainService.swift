//
//  KeychainService.swift
//  SilvaHub
//
//  Secure storage for OAuth tokens using iOS Keychain
//

import Foundation
import Security

class KeychainService {
    static let shared = KeychainService()

    private let serviceName = "com.talkfelipe.SilvaHub"

    private init() {}

    // MARK: - Public Methods

    func saveToken(_ token: String, forKey key: String) -> Bool {
        guard let data = token.data(using: .utf8) else { return false }

        // Delete existing item if present
        deleteToken(forKey: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    func getToken(forKey key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            return nil
        }

        return token
    }

    @discardableResult
    func deleteToken(forKey key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    func deleteAllTokens() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName
        ]

        SecItemDelete(query as CFDictionary)
    }

    // MARK: - Google OAuth Token Keys

    enum TokenKey {
        static let googleAccessToken = "google_access_token"
        static let googleRefreshToken = "google_refresh_token"
        static let googleTokenExpiry = "google_token_expiry"
    }

    // MARK: - Convenience Methods for Google Tokens

    func saveGoogleTokens(accessToken: String, refreshToken: String?, expiryDate: Date?) {
        _ = saveToken(accessToken, forKey: TokenKey.googleAccessToken)

        if let refreshToken = refreshToken {
            _ = saveToken(refreshToken, forKey: TokenKey.googleRefreshToken)
        }

        if let expiryDate = expiryDate {
            let timestamp = String(expiryDate.timeIntervalSince1970)
            _ = saveToken(timestamp, forKey: TokenKey.googleTokenExpiry)
        }
    }

    func getGoogleAccessToken() -> String? {
        return getToken(forKey: TokenKey.googleAccessToken)
    }

    func getGoogleRefreshToken() -> String? {
        return getToken(forKey: TokenKey.googleRefreshToken)
    }

    func getGoogleTokenExpiryDate() -> Date? {
        guard let timestamp = getToken(forKey: TokenKey.googleTokenExpiry),
              let interval = Double(timestamp) else {
            return nil
        }
        return Date(timeIntervalSince1970: interval)
    }

    func isGoogleTokenExpired() -> Bool {
        guard let expiryDate = getGoogleTokenExpiryDate() else {
            return true
        }
        // Consider expired if less than 5 minutes remaining
        return expiryDate.timeIntervalSinceNow < 300
    }

    func clearGoogleTokens() {
        deleteToken(forKey: TokenKey.googleAccessToken)
        deleteToken(forKey: TokenKey.googleRefreshToken)
        deleteToken(forKey: TokenKey.googleTokenExpiry)
    }
}
