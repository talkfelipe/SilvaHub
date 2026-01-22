//
//  FamilyViewModel.swift
//  SilvaHub
//
//  Family management view model
//

import Foundation
import Combine

@MainActor
class FamilyViewModel: ObservableObject {
    @Published var familyMembers: [FamilyMember] = []
    @Published var family: Family?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let firebaseService = FirebaseService.shared

    func loadFamilyMembers(familyId: String) async {
        isLoading = true

        do {
            familyMembers = try await firebaseService.getFamilyMembers(familyId: familyId)
            family = try await firebaseService.getFamily(familyId: familyId)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func createFamily(name: String, userId: String) async -> String? {
        isLoading = true

        let inviteCode = generateInviteCode()
        let family = Family(
            name: name,
            memberIds: [userId],
            createdBy: userId,
            createdAt: Date(),
            inviteCode: inviteCode
        )

        do {
            let familyId = try await firebaseService.createFamily(family)
            isLoading = false
            return familyId
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return nil
        }
    }

    func joinFamily(userId: String, inviteCode: String) async -> String? {
        isLoading = true
        errorMessage = nil

        do {
            let familyId = try await firebaseService.joinFamilyByCode(userId: userId, inviteCode: inviteCode)
            isLoading = false

            if familyId == nil {
                errorMessage = "Invalid invite code or family not found"
            }

            return familyId
        } catch {
            errorMessage = "Error: \(error.localizedDescription)"
            isLoading = false
            return nil
        }
    }

    private func generateInviteCode() -> String {
        let characters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return String((0..<6).map { _ in characters.randomElement()! })
    }
}
