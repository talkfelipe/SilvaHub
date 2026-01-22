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

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case name
        case familyId
        case createdAt
        case profileColor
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
