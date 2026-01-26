//
//  CalendarViewModel.swift
//  SilvaHub
//
//  Calendar view model
//

import Foundation
import FirebaseFirestore
import Combine

@MainActor
class CalendarViewModel: ObservableObject {
    @Published var events: [CalendarEvent] = []
    @Published var selectedDate = Date()
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Google Calendar sync state
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncError: String?

    private let firebaseService = FirebaseService.shared
    private let calendarSyncService = CalendarSyncService.shared
    private var eventsListener: ListenerRegistration?

    func observeEvents(familyId: String, currentUserId: String) {
        eventsListener?.remove()
        eventsListener = firebaseService.observeEvents(familyId: familyId, currentUserId: currentUserId) { [weak self] events in
            self?.events = events
        }
    }

    func loadEvents(familyId: String, for date: Date) async {
        isLoading = true
        let calendar = Calendar.current
        let startDate = calendar.startOfDay(for: date)
        guard let endDate = calendar.date(byAdding: .day, value: 1, to: startDate) else { return }

        do {
            events = try await firebaseService.getEvents(
                familyId: familyId,
                startDate: startDate,
                endDate: endDate
            )
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func eventsForDate(_ date: Date) -> [CalendarEvent] {
        let calendar = Calendar.current
        return events.filter { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
    }

    func createEvent(
        title: String,
        description: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool,
        category: EventCategory,
        location: String?,
        reminderMinutes: Int?,
        notes: String?,
        recurrence: RecurrenceType,
        recurrenceEndDate: Date?,
        attendeeIds: [String],
        familyId: String,
        userId: String
    ) async -> Bool {
        isLoading = true
        errorMessage = nil

        let event = CalendarEvent(
            title: title,
            description: description,
            startDate: startDate,
            endDate: endDate,
            isAllDay: isAllDay,
            category: category,
            createdBy: userId,
            familyId: familyId,
            attendeeIds: attendeeIds,
            location: location,
            reminderMinutes: reminderMinutes,
            notes: notes,
            recurrence: recurrence,
            recurrenceEndDate: recurrenceEndDate,
            createdAt: Date(),
            updatedAt: Date()
        )

        do {
            _ = try await firebaseService.createEvent(event)
            isLoading = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }

    func updateEvent(_ event: CalendarEvent) async -> Bool {
        var updatedEvent = event
        updatedEvent.updatedAt = Date()

        do {
            try await firebaseService.updateEvent(updatedEvent)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func deleteEvent(eventId: String) async -> Bool {
        do {
            try await firebaseService.deleteEvent(eventId: eventId)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func scheduleNotification(for event: CalendarEvent) {
        guard let reminderMinutes = event.reminderMinutes else { return }

        let content = UNMutableNotificationContent()
        content.title = event.title
        content.body = event.description
        content.sound = .default

        let triggerDate = Calendar.current.date(
            byAdding: .minute,
            value: -reminderMinutes,
            to: event.startDate
        )

        if let triggerDate = triggerDate {
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: triggerDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

            let request = UNNotificationRequest(
                identifier: event.id ?? UUID().uuidString,
                content: content,
                trigger: trigger
            )

            UNUserNotificationCenter.current().add(request)
        }
    }

    // MARK: - Google Calendar Sync

    func syncWithGoogleCalendar(userId: String, familyId: String) async {
        guard !isSyncing else { return }

        isSyncing = true
        syncError = nil

        do {
            let result = try await calendarSyncService.performSync(
                userId: userId,
                familyId: familyId
            )

            lastSyncDate = Date()
            print("Sync completed: \(result.imported) new, \(result.updated) updated")
        } catch {
            syncError = error.localizedDescription
            print("Sync failed: \(error.localizedDescription)")
        }

        isSyncing = false
    }

    func clearSyncedEvents(familyId: String) async {
        do {
            try await calendarSyncService.deleteSyncedEvents(familyId: familyId)
        } catch {
            errorMessage = "Failed to clear synced events"
        }
    }

    deinit {
        eventsListener?.remove()
    }
}
