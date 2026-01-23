//
//  AuthViewModel.swift
//  SilvaHub
//
//  Authentication view model
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine
import GoogleSignIn
import UIKit

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var errorMessage: String?
    @Published var isLoading = false

    // Google Calendar linking state
    @Published var isGoogleLinked = false
    @Published var googleEmail: String?

    private let firebaseService = FirebaseService.shared
    private let googleAuthService = GoogleAuthService.shared

    init() {
        checkAuthState()
    }

    func checkAuthState() {
        if let firebaseUser = Auth.auth().currentUser {
            isAuthenticated = true
            Task {
                await loadCurrentUser(userId: firebaseUser.uid)
            }
        }
    }

    func signUp(email: String, password: String, name: String) async {
        isLoading = true
        errorMessage = nil

        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)

            let colors = ["#FF6B6B", "#4ECDC4", "#45B7D1", "#FFA07A", "#98D8C8", "#F7DC6F"]
            let randomColor = colors.randomElement() ?? "#4ECDC4"

            let newUser = User(
                id: result.user.uid,
                email: email,
                name: name,
                familyId: nil,
                createdAt: Date(),
                profileColor: randomColor
            )

            try await firebaseService.createUser(newUser)
            currentUser = newUser
            isAuthenticated = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            await loadCurrentUser(userId: result.user.uid)
            isAuthenticated = true
            print("✅ User authenticated successfully: \(result.user.email ?? "unknown")")
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
            // Also sign out of Google
            GIDSignIn.sharedInstance.signOut()
            KeychainService.shared.clearGoogleTokens()

            isAuthenticated = false
            currentUser = nil
            isGoogleLinked = false
            googleEmail = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadCurrentUser(userId: String) async {
        do {
            currentUser = try await firebaseService.getUser(userId: userId)
            updateGoogleLinkingState()
        } catch {
            errorMessage = "Failed to load user data"
        }
    }

    func updateUserProfile(name: String) async {
        guard var user = currentUser else { return }
        user.name = name

        do {
            try await firebaseService.updateUser(user)
            currentUser = user
        } catch {
            errorMessage = "Failed to update profile"
        }
    }

    // MARK: - Google Sign-In

    func signInWithGoogle(presentingViewController: UIViewController) async {
        isLoading = true
        errorMessage = nil

        do {
            let credential = try await googleAuthService.signInWithGoogle(
                presentingViewController: presentingViewController
            )

            let result = try await Auth.auth().signIn(with: credential)

            // Get Google user info
            let googleUser = GIDSignIn.sharedInstance.currentUser
            let googleUserId = googleUser?.userID ?? ""
            let googleEmail = googleUser?.profile?.email ?? result.user.email ?? ""
            let displayName = googleUser?.profile?.name ?? result.user.displayName ?? "User"

            // Check if user exists in Firestore
            if let existingUser = try? await firebaseService.getUser(userId: result.user.uid) {
                // Existing user - update Google linking info
                var updatedUser = existingUser
                updatedUser.googleUserId = googleUserId
                updatedUser.googleEmail = googleEmail
                updatedUser.isGoogleCalendarLinked = true
                try await firebaseService.updateUser(updatedUser)
                currentUser = updatedUser
            } else {
                // New user - create account
                let colors = ["#FF6B6B", "#4ECDC4", "#45B7D1", "#FFA07A", "#98D8C8", "#F7DC6F"]
                let randomColor = colors.randomElement() ?? "#4ECDC4"

                let newUser = User(
                    id: result.user.uid,
                    email: googleEmail,
                    name: displayName,
                    familyId: nil,
                    createdAt: Date(),
                    profileColor: randomColor,
                    googleUserId: googleUserId,
                    googleEmail: googleEmail,
                    isGoogleCalendarLinked: true
                )

                try await firebaseService.createUser(newUser)
                currentUser = newUser
            }

            updateGoogleLinkingState()
            isAuthenticated = true
            print("User signed in with Google: \(result.user.email ?? "unknown")")
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Link Google Account (for existing email/password users)

    func linkGoogleAccount(presentingViewController: UIViewController) async {
        isLoading = true
        errorMessage = nil

        do {
            let result = try await googleAuthService.linkGoogleAccount(
                presentingViewController: presentingViewController
            )

            // Link the credential to the existing Firebase user
            if let firebaseUser = Auth.auth().currentUser {
                try await firebaseUser.link(with: result.credential)
            }

            // Update user in Firestore
            guard var user = currentUser else { return }
            user.googleUserId = result.googleUserId
            user.googleEmail = result.googleEmail
            user.isGoogleCalendarLinked = true

            try await firebaseService.updateUser(user)
            currentUser = user
            updateGoogleLinkingState()

            print("Google account linked successfully")
        } catch let error as NSError {
            if error.code == AuthErrorCode.credentialAlreadyInUse.rawValue {
                errorMessage = "This Google account is already linked to another user"
            } else {
                errorMessage = error.localizedDescription
            }
        }

        isLoading = false
    }

    // MARK: - Unlink Google Account

    func unlinkGoogleAccount() async {
        isLoading = true
        errorMessage = nil

        do {
            // Unlink from Firebase Auth if linked as a provider
            if let firebaseUser = Auth.auth().currentUser {
                let providers = firebaseUser.providerData.map { $0.providerID }
                if providers.contains("google.com") && providers.count > 1 {
                    // Only unlink if there's another auth provider
                    _ = try await firebaseUser.unlink(fromProvider: "google.com")
                }
            }

            // Clear Google sign-in
            googleAuthService.unlinkGoogleAccount()

            // Update user in Firestore
            guard var user = currentUser else { return }
            user.googleUserId = nil
            user.googleEmail = nil
            user.isGoogleCalendarLinked = false
            user.lastGoogleSyncAt = nil

            try await firebaseService.updateUser(user)
            currentUser = user
            updateGoogleLinkingState()

            print("Google account unlinked successfully")
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Helper Methods

    private func updateGoogleLinkingState() {
        isGoogleLinked = currentUser?.isGoogleCalendarLinked ?? false
        googleEmail = currentUser?.googleEmail
    }

    func refreshGoogleLinkingState() {
        updateGoogleLinkingState()
    }
}
