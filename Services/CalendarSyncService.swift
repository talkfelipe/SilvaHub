//
//  CalendarSyncService.swift
//  SilvaHub
//
//  Orchestrates syncing events from Google Calendar to Firestore
//

import Foundation

class CalendarSyncService {
    static let shared = CalendarSyncService()

    private let googleCalendarService = GoogleCalendarService.shared
    private let firebaseService = FirebaseService.shared

    private init() {}

    // MARK: - Main Sync

    func performSync(userId: String, familyId: String) async throws -> SyncResult {
        print("Starting Google Calendar sync for user: \(userId)")

        // Sync events for the next 3 months
        let calendar = Calendar.current
        let now = Date()
        let threeMonthsAgo = calendar.date(byAdding: .month, value: -1, to: now) ?? now
        let threeMonthsFromNow = calendar.date(byAdding: .month, value: 3, to: now) ?? now

        let result = try await importFromGoogle(
            userId: userId,
            familyId: familyId,
            timeMin: threeMonthsAgo,
            timeMax: threeMonthsFromNow
        )

        print("Sync completed: \(result.imported) imported, \(result.updated) updated, \(result.skipped) skipped")
        return result
    }

    // MARK: - Import from Google

    func importFromGoogle(
        userId: String,
        familyId: String,
        timeMin: Date,
        timeMax: Date,
        calendarId: String = "primary"
    ) async throws -> SyncResult {
        var imported = 0
        var updated = 0
        var skipped = 0

        // Fetch events from Google Calendar
        let googleEvents = try await googleCalendarService.fetchEvents(
            calendarId: calendarId,
            timeMin: timeMin,
            timeMax: timeMax
        )

        // Get existing events from Firestore that were synced from Google
        let existingEvents = try await firebaseService.getEvents(
            familyId: familyId,
            startDate: timeMin,
            endDate: timeMax
        )

        // Create a map of existing events by Google event ID for quick lookup
        var existingByGoogleId: [String: CalendarEvent] = [:]
        for event in existingEvents {
            if let googleId = event.googleCalendarEventId {
                existingByGoogleId[googleId] = event
            }
        }

        // Process each Google event
        for googleEvent in googleEvents {
            // Skip cancelled events
            if googleEvent.status == "cancelled" {
                skipped += 1
                continue
            }

            let calendarEvent = convertToCalendarEvent(
                googleEvent: googleEvent,
                userId: userId,
                familyId: familyId,
                calendarId: calendarId
            )

            if let existingEvent = existingByGoogleId[googleEvent.eventId] {
                // Update existing event if Google event was updated more recently
                if let googleUpdated = googleEvent.updated,
                   googleUpdated > existingEvent.updatedAt {
                    var updatedEvent = calendarEvent
                    updatedEvent.id = existingEvent.id
                    try await firebaseService.updateEvent(updatedEvent)
                    updated += 1
                } else {
                    skipped += 1
                }
            } else {
                // Create new event
                _ = try await firebaseService.createEvent(calendarEvent)
                imported += 1
            }
        }

        return SyncResult(imported: imported, updated: updated, skipped: skipped)
    }

    // MARK: - Convert Google Event to CalendarEvent

    func convertToCalendarEvent(
        googleEvent: GoogleCalendarEvent,
        userId: String,
        familyId: String,
        calendarId: String
    ) -> CalendarEvent {
        // Infer category from event title/description
        let category = inferCategory(from: googleEvent)

        return CalendarEvent(
            title: googleEvent.summary ?? "Untitled Event",
            description: googleEvent.description ?? "",
            startDate: googleEvent.startDate,
            endDate: googleEvent.endDate,
            isAllDay: googleEvent.isAllDay,
            category: category,
            createdBy: userId,
            familyId: familyId,
            attendeeIds: [],
            location: googleEvent.location,
            reminderMinutes: nil,
            notes: nil,
            recurrence: googleEvent.recurrence != nil ? .weekly : .none,
            recurrenceEndDate: nil,
            createdAt: googleEvent.created ?? Date(),
            updatedAt: googleEvent.updated ?? Date(),
            googleCalendarEventId: googleEvent.eventId,
            googleCalendarId: calendarId,
            syncSource: .googleCalendar,
            lastSyncedAt: Date()
        )
    }

    // MARK: - Category Inference

    private func inferCategory(from event: GoogleCalendarEvent) -> EventCategory {
        let text = "\(event.summary ?? "") \(event.description ?? "")".lowercased()

        if text.contains("work") || text.contains("meeting") || text.contains("office") {
            return .work
        }
        if text.contains("doctor") || text.contains("dentist") || text.contains("medical") || text.contains("hospital") {
            return .health
        }
        if text.contains("kid") || text.contains("school") || text.contains("pickup") || text.contains("drop off") {
            return .kids
        }
        if text.contains("family") || text.contains("dinner") || text.contains("birthday") {
            return .family
        }
        if text.contains("appointment") {
            return .appointment
        }
        if text.contains("holiday") || text.contains("vacation") {
            return .holiday
        }

        return .personal
    }

    // MARK: - Delete Synced Events

    func deleteSyncedEvents(familyId: String) async throws {
        let calendar = Calendar.current
        let now = Date()
        let threeMonthsAgo = calendar.date(byAdding: .month, value: -1, to: now) ?? now
        let threeMonthsFromNow = calendar.date(byAdding: .month, value: 3, to: now) ?? now

        let events = try await firebaseService.getEvents(
            familyId: familyId,
            startDate: threeMonthsAgo,
            endDate: threeMonthsFromNow
        )

        for event in events {
            if event.syncSource == .googleCalendar, let eventId = event.id {
                try await firebaseService.deleteEvent(eventId: eventId)
            }
        }
    }
}

// MARK: - Sync Result

struct SyncResult {
    let imported: Int
    let updated: Int
    let skipped: Int

    var totalProcessed: Int {
        return imported + updated + skipped
    }
}
