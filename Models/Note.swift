//
//  Note.swift
//  SilvaHub
//
//  Note model with checklist support
//

import Foundation
import FirebaseFirestore

enum NoteType: String, Codable {
    case text
    case checklist
}

enum NoteCategory: String, Codable, CaseIterable {
    case general = "General"
    case shopping = "Shopping"
    case wishlist = "Wishlist"
    case todo = "To-Do"
    case ideas = "Ideas"
    case recipes = "Recipes"

    var icon: String {
        switch self {
        case .general: return "note.text"
        case .shopping: return "cart"
        case .wishlist: return "heart"
        case .todo: return "checkmark.circle"
        case .ideas: return "lightbulb"
        case .recipes: return "fork.knife"
        }
    }
}

enum NoteColor: String, Codable, CaseIterable {
    case white = "#FFFFFF"
    case yellow = "#FFF59D"
    case green = "#C8E6C9"
    case blue = "#BBDEFB"
    case purple = "#E1BEE7"
    case pink = "#F8BBD0"
    case orange = "#FFE0B2"
    case teal = "#B2DFDB"
    case brown = "#D7CCC8"
    case gray = "#CFD8DC"

    var displayName: String {
        switch self {
        case .white: return "White"
        case .yellow: return "Yellow"
        case .green: return "Green"
        case .blue: return "Blue"
        case .purple: return "Purple"
        case .pink: return "Pink"
        case .orange: return "Orange"
        case .teal: return "Teal"
        case .brown: return "Brown"
        case .gray: return "Gray"
        }
    }
}

struct ChecklistItem: Identifiable, Codable, Equatable {
    var id: String
    var text: String
    var isCompleted: Bool
    var createdAt: Date

    init(id: String = UUID().uuidString, text: String, isCompleted: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.text = text
        self.isCompleted = isCompleted
        self.createdAt = createdAt
    }
}

struct Note: Identifiable, Codable {
    @DocumentID var id: String?
    var title: String
    var content: String
    var noteType: NoteType
    var checklistItems: [ChecklistItem]
    var category: NoteCategory
    var familyId: String
    var createdBy: String
    var createdByName: String
    var color: NoteColor
    var isPinned: Bool
    var isArchived: Bool
    var labels: [String]
    var createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case content
        case noteType
        case checklistItems
        case category
        case familyId
        case createdBy
        case createdByName
        case color
        case isPinned
        case isArchived
        case labels
        case createdAt
        case updatedAt
    }

    init(id: String? = nil,
         title: String,
         content: String = "",
         noteType: NoteType = .text,
         checklistItems: [ChecklistItem] = [],
         category: NoteCategory = .general,
         familyId: String,
         createdBy: String,
         createdByName: String,
         color: NoteColor = .white,
         isPinned: Bool = false,
         isArchived: Bool = false,
         labels: [String] = [],
         createdAt: Date = Date(),
         updatedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.content = content
        self.noteType = noteType
        self.checklistItems = checklistItems
        self.category = category
        self.familyId = familyId
        self.createdBy = createdBy
        self.createdByName = createdByName
        self.color = color
        self.isPinned = isPinned
        self.isArchived = isArchived
        self.labels = labels
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    // Helper computed properties for checklists
    var completedItemsCount: Int {
        checklistItems.filter { $0.isCompleted }.count
    }

    var totalItemsCount: Int {
        checklistItems.count
    }

    var isChecklistComplete: Bool {
        !checklistItems.isEmpty && completedItemsCount == totalItemsCount
    }
}
