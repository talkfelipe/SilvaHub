//
//  User.swift
//  SilvaHub
//
//  User and Family Member models
//

import Foundation
import FirebaseFirestore

struct User: Identifiable, Codable {
    @DocumentID var id: String?
    var email: String
    var name: String
    var familyId: String?
    var createdAt: Date
    var profileColor: String // Hex color for visual identification

    // Google Calendar integration fields
    var googleUserId: String?
    var googleEmail: String?
    var isGoogleCalendarLinked: Bool
    var lastGoogleSyncAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case name
        case familyId
        case createdAt
        case profileColor
        case googleUserId
        case googleEmail
        case isGoogleCalendarLinked
        case lastGoogleSyncAt
    }

    init(id: String? = nil,
         email: String,
         name: String,
         familyId: String? = nil,
         createdAt: Date,
         profileColor: String,
         googleUserId: String? = nil,
         googleEmail: String? = nil,
         isGoogleCalendarLinked: Bool = false,
         lastGoogleSyncAt: Date? = nil) {
        self.id = id
        self.email = email
        self.name = name
        self.familyId = familyId
        self.createdAt = createdAt
        self.profileColor = profileColor
        self.googleUserId = googleUserId
        self.googleEmail = googleEmail
        self.isGoogleCalendarLinked = isGoogleCalendarLinked
        self.lastGoogleSyncAt = lastGoogleSyncAt
    }
}

struct Family: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var memberIds: [String]
    var createdBy: String
    var createdAt: Date
    var inviteCode: String // For inviting family members

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case memberIds
        case createdBy
        case createdAt
        case inviteCode
    }
}

struct FamilyMember: Identifiable, Codable {
    var id: String
    var name: String
    var email: String
    var profileColor: String
}
