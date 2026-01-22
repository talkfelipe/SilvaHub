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

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var errorMessage: String?
    @Published var isLoading = false

    private let firebaseService = FirebaseService.shared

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
            isAuthenticated = false
            currentUser = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadCurrentUser(userId: String) async {
        do {
            currentUser = try await firebaseService.getUser(userId: userId)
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
}
