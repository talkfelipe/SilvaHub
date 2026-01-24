//
//  GoogleAuthService.swift
//  SilvaHub
//
//  Handles Google Sign-In authentication with Calendar scope
//

import Foundation
import GoogleSignIn
import FirebaseAuth
import UIKit

class GoogleAuthService {
    static let shared = GoogleAuthService()

    private let keychainService = KeychainService.shared

    // Google API scopes
    private let calendarScope = "https://www.googleapis.com/auth/calendar.readonly"
    private let tasksScope = "https://www.googleapis.com/auth/tasks.readonly"

    private var allScopes: [String] {
        [calendarScope, tasksScope]
    }

    private init() {}

    // MARK: - Sign In with Google (for new users or login)

    func signInWithGoogle(presentingViewController: UIViewController) async throws -> AuthCredential {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                // Ensure the presenting view's window is key and visible
                presentingViewController.view.window?.makeKeyAndVisible()

                GIDSignIn.sharedInstance.signIn(
                    withPresenting: presentingViewController,
                    hint: nil,
                    additionalScopes: self.allScopes
                ) { result, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                        return
                    }

                    guard let user = result?.user,
                          let idToken = user.idToken?.tokenString else {
                        continuation.resume(throwing: GoogleAuthError.missingToken)
                        return
                    }

                    let accessToken = user.accessToken.tokenString

                    // Save tokens to keychain
                    self.keychainService.saveGoogleTokens(
                        accessToken: accessToken,
                        refreshToken: user.refreshToken.tokenString,
                        expiryDate: user.accessToken.expirationDate
                    )

                    // Create Firebase credential
                    let credential = GoogleAuthProvider.credential(
                        withIDToken: idToken,
                        accessToken: accessToken
                    )

                    continuation.resume(returning: credential)
                }
            }
        }
    }

    // MARK: - Link Google Account to Existing User

    func linkGoogleAccount(presentingViewController: UIViewController) async throws -> (credential: AuthCredential, googleUserId: String, googleEmail: String) {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                // Ensure the presenting view's window is key and visible
                presentingViewController.view.window?.makeKeyAndVisible()

                GIDSignIn.sharedInstance.signIn(
                    withPresenting: presentingViewController,
                    hint: nil,
                    additionalScopes: self.allScopes
                ) { result, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                        return
                    }

                    guard let user = result?.user,
                          let idToken = user.idToken?.tokenString else {
                        continuation.resume(throwing: GoogleAuthError.missingToken)
                        return
                    }

                    let accessToken = user.accessToken.tokenString

                    // Save tokens to keychain
                    self.keychainService.saveGoogleTokens(
                        accessToken: accessToken,
                        refreshToken: user.refreshToken.tokenString,
                        expiryDate: user.accessToken.expirationDate
                    )

                    let credential = GoogleAuthProvider.credential(
                        withIDToken: idToken,
                        accessToken: accessToken
                    )

                    let googleUserId = user.userID ?? ""
                    let googleEmail = user.profile?.email ?? ""

                    continuation.resume(returning: (credential, googleUserId, googleEmail))
                }
            }
        }
    }

    // MARK: - Token Management

    func refreshTokenIfNeeded() async throws -> String {
        // Check if token needs refresh
        guard keychainService.isGoogleTokenExpired() else {
            if let token = keychainService.getGoogleAccessToken() {
                return token
            }
            throw GoogleAuthError.noStoredToken
        }

        // Attempt to restore previous sign-in and refresh
        return try await withCheckedThrowingContinuation { continuation in
            GIDSignIn.sharedInstance.restorePreviousSignIn { user, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let user = user else {
                    continuation.resume(throwing: GoogleAuthError.noStoredToken)
                    return
                }

                // Refresh the access token
                user.refreshTokensIfNeeded { user, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                        return
                    }

                    guard let user = user else {
                        continuation.resume(throwing: GoogleAuthError.refreshFailed)
                        return
                    }

                    let accessToken = user.accessToken.tokenString

                    // Update stored tokens
                    self.keychainService.saveGoogleTokens(
                        accessToken: accessToken,
                        refreshToken: user.refreshToken.tokenString,
                        expiryDate: user.accessToken.expirationDate
                    )

                    continuation.resume(returning: accessToken)
                }
            }
        }
    }

    func getValidAccessToken() async throws -> String {
        return try await refreshTokenIfNeeded()
    }

    // MARK: - Unlink Google Account

    func unlinkGoogleAccount() {
        // Sign out from Google
        GIDSignIn.sharedInstance.signOut()

        // Clear stored tokens
        keychainService.clearGoogleTokens()
    }

    // MARK: - Check if Signed In

    func isSignedIn() -> Bool {
        return GIDSignIn.sharedInstance.currentUser != nil
    }

    func getCurrentUser() -> GIDGoogleUser? {
        return GIDSignIn.sharedInstance.currentUser
    }

    func hasCalendarScope() -> Bool {
        guard let user = GIDSignIn.sharedInstance.currentUser else {
            return false
        }
        return user.grantedScopes?.contains(calendarScope) ?? false
    }

    func hasTasksScope() -> Bool {
        guard let user = GIDSignIn.sharedInstance.currentUser else {
            return false
        }
        return user.grantedScopes?.contains(tasksScope) ?? false
    }
}

// MARK: - Error Types

enum GoogleAuthError: LocalizedError {
    case missingToken
    case noStoredToken
    case refreshFailed
    case notSignedIn

    var errorDescription: String? {
        switch self {
        case .missingToken:
            return "Failed to obtain authentication token from Google"
        case .noStoredToken:
            return "No stored Google authentication token found"
        case .refreshFailed:
            return "Failed to refresh Google authentication token"
        case .notSignedIn:
            return "User is not signed in with Google"
        }
    }
}
