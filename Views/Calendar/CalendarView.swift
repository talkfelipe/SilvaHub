//
//  CalendarView.swift
//  SilvaHub
//
//  Main calendar view
//

import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: CalendarViewModel
    @ObservedObject var familyViewModel: FamilyViewModel
    @State private var showingAddEvent = false
    @State private var selectedEvent: CalendarEvent?
    @State private var selectedDate = Date()

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                CalendarMonthView(selectedDate: $selectedDate, events: viewModel.events)
                    .padding()

                Divider()

                if viewModel.isLoading {
                    ProgressView()
                        .padding()
                } else {
                    EventListView(
                        events: viewModel.eventsForDate(selectedDate),
                        familyMembers: familyViewModel.familyMembers,
                        onEventTap: { event in
                            selectedEvent = event
                        }
                    )
                }

                Spacer()
            }
            .navigationTitle("Calendar")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddEvent = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddEvent) {
                AddEventView(viewModel: viewModel, familyMembers: familyViewModel.familyMembers)
            }
            .sheet(item: $selectedEvent) { event in
                EventDetailView(event: event, viewModel: viewModel, familyMembers: familyViewModel.familyMembers)
            }
        }
    }
}

struct CalendarMonthView: View {
    @Binding var selectedDate: Date
    let events: [CalendarEvent]

    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let calendar = Calendar.current
    private let weekDays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    private var monthDates: [Date] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: selectedDate),
              let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
            return []
        }

        var dates: [Date] = []
        var date = monthFirstWeek.start

        while date <= monthInterval.end {
            dates.append(date)
            guard let nextDate = calendar.date(byAdding: .day, value: 1, to: date) else { break }
            date = nextDate
        }

        return dates
    }

    var body: some View {
        VStack {
            HStack {
                Button(action: previousMonth) {
                    Image(systemName: "chevron.left")
                }

                Spacer()

                Text(selectedDate, format: .dateTime.month(.wide).year())
                    .font(.headline)

                Spacer()

                Button(action: nextMonth) {
                    Image(systemName: "chevron.right")
                }
            }
            .padding(.bottom)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(weekDays, id: \.self) { day in
                    Text(day)
                        .font(.caption)
                        .fontWeight(.bold)
                }

                ForEach(monthDates, id: \.self) { date in
                    DateCell(
                        date: date,
                        selectedDate: $selectedDate,
                        hasEvents: hasEvents(for: date),
                        isCurrentMonth: calendar.isDate(date, equalTo: selectedDate, toGranularity: .month)
                    )
                }
            }
        }
    }

    private func hasEvents(for date: Date) -> Bool {
        events.contains { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
    }

    private func previousMonth() {
        selectedDate = calendar.date(byAdding: .month, value: -1, to: selectedDate) ?? selectedDate
    }

    private func nextMonth() {
        selectedDate = calendar.date(byAdding: .month, value: 1, to: selectedDate) ?? selectedDate
    }
}

struct DateCell: View {
    let date: Date
    @Binding var selectedDate: Date
    let hasEvents: Bool
    let isCurrentMonth: Bool

    private let calendar = Calendar.current

    var body: some View {
        VStack {
            Text("\(calendar.component(.day, from: date))")
                .font(.system(size: 14))
                .foregroundColor(isCurrentMonth ? .primary : .gray)
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(isSelected ? Color.blue : Color.clear)
                )
                .foregroundColor(isSelected ? .white : .primary)
                .overlay(
                    Circle()
                        .stroke(isToday ? Color.blue : Color.clear, lineWidth: 2)
                )

            if hasEvents {
                Circle()
                    .fill(Color.orange)
                    .frame(width: 4, height: 4)
            }
        }
        .onTapGesture {
            selectedDate = date
        }
    }

    private var isSelected: Bool {
        calendar.isDate(date, inSameDayAs: selectedDate)
    }

    private var isToday: Bool {
        calendar.isDateInToday(date)
    }
}

struct EventListView: View {
    let events: [CalendarEvent]
    let familyMembers: [FamilyMember]
    let onEventTap: (CalendarEvent) -> Void

    var body: some View {
        ScrollView {
            if events.isEmpty {
                VStack {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                        .padding()
                    Text("No events for this day")
                        .foregroundColor(.gray)
                }
                .padding(.top, 40)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(events.sorted(by: { $0.startDate < $1.startDate })) { event in
                        EventRow(event: event, familyMembers: familyMembers)
                            .onTapGesture {
                                onEventTap(event)
                            }
                    }
                }
                .padding()
            }
        }
    }
}

struct EventRow: View {
    let event: CalendarEvent
    let familyMembers: [FamilyMember]

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle()
                .fill(Color(hex: event.category.color))
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.headline)

                if !event.description.isEmpty {
                    Text(event.description)
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }

                HStack {
                    Image(systemName: "clock")
                        .font(.caption)
                    Text(timeString)
                        .font(.caption)

                    if let location = event.location, !location.isEmpty {
                        Image(systemName: "location")
                            .font(.caption)
                        Text(location)
                            .font(.caption)
                    }
                }
                .foregroundColor(.secondary)

                if !event.attendeeIds.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(attendees, id: \.id) { member in
                            Circle()
                                .fill(Color(hex: member.profileColor))
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Text(member.name.prefix(1))
                                        .font(.caption2)
                                        .foregroundColor(.white)
                                )
                        }
                    }
                }
            }

            Spacer()

            VStack(spacing: 4) {
                if event.syncSource == .googleCalendar {
                    Image(systemName: "g.circle.fill")
                        .foregroundColor(.blue)
                        .font(.caption)
                }

                if event.recurrence != .none {
                    Image(systemName: "repeat")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }

    private var timeString: String {
        if event.isAllDay {
            return "All Day"
        } else {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return "\(formatter.string(from: event.startDate)) - \(formatter.string(from: event.endDate))"
        }
    }

    private var attendees: [FamilyMember] {
        familyMembers.filter { event.attendeeIds.contains($0.id) }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
