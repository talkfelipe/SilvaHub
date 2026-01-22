//
//  Event.swift
//  SilvaHub
//
//  Calendar event model
//

import Foundation
import FirebaseFirestore

enum EventCategory: String, Codable, CaseIterable {
    case work = "Work"
    case personal = "Personal"
    case family = "Family"
    case kids = "Kids"
    case health = "Health"
    case appointment = "Appointment"
    case holiday = "Holiday"
    case other = "Other"

    var color: String {
        switch self {
        case .work: return "#3B82F6" // Blue
        case .personal: return "#8B5CF6" // Purple
        case .family: return "#10B981" // Green
        case .kids: return "#F59E0B" // Orange
        case .health: return "#EF4444" // Red
        case .appointment: return "#06B6D4" // Cyan
        case .holiday: return "#EC4899" // Pink
        case .other: return "#6B7280" // Gray
        }
    }
}

enum RecurrenceType: String, Codable {
    case none = "None"
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
    case yearly = "Yearly"
}

struct CalendarEvent: Identifiable, Codable {
    @DocumentID var id: String?
    var title: String
    var description: String
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var category: EventCategory
    var createdBy: String // User ID
    var familyId: String
    var attendeeIds: [String] // User IDs
    var location: String?
    var reminderMinutes: Int? // Minutes before event to remind
    var notes: String?
    var recurrence: RecurrenceType
    var recurrenceEndDate: Date?
    var createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case description
        case startDate
        case endDate
        case isAllDay
        case category
        case createdBy
        case familyId
        case attendeeIds
        case location
        case reminderMinutes
        case notes
        case recurrence
        case recurrenceEndDate
        case createdAt
        case updatedAt
    }
}

struct EventComment: Identifiable, Codable {
    @DocumentID var id: String?
    var eventId: String
    var userId: String
    var userName: String
    var comment: String
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case eventId
        case userId
        case userName
        case comment
        case createdAt
    }
}
