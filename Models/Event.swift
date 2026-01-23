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

enum SyncSource: String, Codable {
    case local
    case googleCalendar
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

    // Google Calendar sync tracking fields
    var googleCalendarEventId: String?  // Google's event ID
    var googleCalendarId: String?       // Calendar ID (e.g., "primary")
    var syncSource: SyncSource          // .local or .googleCalendar
    var lastSyncedAt: Date?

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
        case googleCalendarEventId
        case googleCalendarId
        case syncSource
        case lastSyncedAt
    }

    init(id: String? = nil,
         title: String,
         description: String,
         startDate: Date,
         endDate: Date,
         isAllDay: Bool,
         category: EventCategory,
         createdBy: String,
         familyId: String,
         attendeeIds: [String],
         location: String? = nil,
         reminderMinutes: Int? = nil,
         notes: String? = nil,
         recurrence: RecurrenceType,
         recurrenceEndDate: Date? = nil,
         createdAt: Date,
         updatedAt: Date,
         googleCalendarEventId: String? = nil,
         googleCalendarId: String? = nil,
         syncSource: SyncSource = .local,
         lastSyncedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.description = description
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.category = category
        self.createdBy = createdBy
        self.familyId = familyId
        self.attendeeIds = attendeeIds
        self.location = location
        self.reminderMinutes = reminderMinutes
        self.notes = notes
        self.recurrence = recurrence
        self.recurrenceEndDate = recurrenceEndDate
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.googleCalendarEventId = googleCalendarEventId
        self.googleCalendarId = googleCalendarId
        self.syncSource = syncSource
        self.lastSyncedAt = lastSyncedAt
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
