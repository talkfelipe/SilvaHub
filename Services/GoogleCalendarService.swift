//
//  GoogleCalendarService.swift
//  SilvaHub
//
//  Fetches events from Google Calendar API
//

import Foundation

class GoogleCalendarService {
    static let shared = GoogleCalendarService()

    private let googleAuthService = GoogleAuthService.shared
    private let baseURL = "https://www.googleapis.com/calendar/v3"

    private init() {}

    // MARK: - Fetch Events

    func fetchEvents(
        calendarId: String = "primary",
        timeMin: Date,
        timeMax: Date
    ) async throws -> [GoogleCalendarEvent] {
        let accessToken = try await googleAuthService.getValidAccessToken()

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        var components = URLComponents(string: "\(baseURL)/calendars/\(calendarId)/events")!
        components.queryItems = [
            URLQueryItem(name: "timeMin", value: formatter.string(from: timeMin)),
            URLQueryItem(name: "timeMax", value: formatter.string(from: timeMax)),
            URLQueryItem(name: "singleEvents", value: "true"),
            URLQueryItem(name: "orderBy", value: "startTime"),
            URLQueryItem(name: "maxResults", value: "250")
        ]

        guard let url = components.url else {
            throw GoogleCalendarError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GoogleCalendarError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            throw GoogleCalendarError.unauthorized
        }

        guard httpResponse.statusCode == 200 else {
            throw GoogleCalendarError.apiError(statusCode: httpResponse.statusCode)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom(googleDateDecodingStrategy)

        let eventsResponse = try decoder.decode(GoogleCalendarEventsResponse.self, from: data)
        return eventsResponse.items ?? []
    }

    // MARK: - Date Decoding Strategy

    private nonisolated func googleDateDecodingStrategy(decoder: Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        let dateString = try container.decode(String.self)

        // Try ISO8601 with fractional seconds first
        let iso8601Formatter = ISO8601DateFormatter()
        iso8601Formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso8601Formatter.date(from: dateString) {
            return date
        }

        // Try ISO8601 without fractional seconds
        iso8601Formatter.formatOptions = [.withInternetDateTime]
        if let date = iso8601Formatter.date(from: dateString) {
            return date
        }

        // Try date-only format (for all-day events)
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        dateFormatter.timeZone = TimeZone.current
        if let date = dateFormatter.date(from: dateString) {
            return date
        }

        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Cannot decode date from: \(dateString)"
        )
    }
}

// MARK: - Response Models

struct GoogleCalendarEventsResponse: Codable {
    let kind: String?
    let summary: String?
    let items: [GoogleCalendarEvent]?
    let nextPageToken: String?
}

struct GoogleCalendarEvent: Codable, Identifiable {
    var id: String { eventId }

    let eventId: String
    let summary: String?
    let description: String?
    let location: String?
    let start: GoogleCalendarDateTime
    let end: GoogleCalendarDateTime
    let status: String?
    let created: Date?
    let updated: Date?
    let creator: GoogleCalendarAttendee?
    let organizer: GoogleCalendarAttendee?
    let attendees: [GoogleCalendarAttendee]?
    let recurrence: [String]?
    let recurringEventId: String?

    enum CodingKeys: String, CodingKey {
        case eventId = "id"
        case summary
        case description
        case location
        case start
        case end
        case status
        case created
        case updated
        case creator
        case organizer
        case attendees
        case recurrence
        case recurringEventId
    }

    var isAllDay: Bool {
        return start.date != nil && end.date != nil
    }

    var startDate: Date {
        if let dateTime = start.dateTime {
            return dateTime
        }
        if let dateString = start.date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone.current
            return formatter.date(from: dateString) ?? Date()
        }
        return Date()
    }

    var endDate: Date {
        if let dateTime = end.dateTime {
            return dateTime
        }
        if let dateString = end.date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone.current
            // For all-day events, end date is exclusive, so subtract a day
            if let date = formatter.date(from: dateString) {
                return Calendar.current.date(byAdding: .second, value: -1, to: date) ?? date
            }
        }
        return Date()
    }
}

struct GoogleCalendarDateTime: Codable {
    let date: String?       // For all-day events (yyyy-MM-dd)
    let dateTime: Date?     // For timed events
    let timeZone: String?
}

struct GoogleCalendarAttendee: Codable {
    let email: String?
    let displayName: String?
    let responseStatus: String?
    let organizer: Bool?
    let self_: Bool?

    enum CodingKeys: String, CodingKey {
        case email
        case displayName
        case responseStatus
        case organizer
        case self_ = "self"
    }
}

// MARK: - Errors

enum GoogleCalendarError: LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case apiError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid calendar API URL"
        case .invalidResponse:
            return "Invalid response from calendar API"
        case .unauthorized:
            return "Calendar access not authorized. Please reconnect your Google account."
        case .apiError(let statusCode):
            return "Calendar API error (status: \(statusCode))"
        }
    }
}
