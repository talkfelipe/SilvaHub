//
//  AddEventView.swift
//  SilvaHub
//
//  Add/Edit event view
//

import SwiftUI

struct AddEventView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: CalendarViewModel
    let familyMembers: [FamilyMember]

    @State private var title = ""
    @State private var description = ""
    @State private var startDate = Date()
    @State private var endDate = Date().addingTimeInterval(3600)
    @State private var isAllDay = false
    @State private var category: EventCategory = .personal
    @State private var location = ""
    @State private var notes = ""
    @State private var reminderEnabled = false
    @State private var reminderMinutes = 15
    @State private var recurrence: RecurrenceType = .none
    @State private var recurrenceEndDate = Date().addingTimeInterval(86400 * 30)
    @State private var selectedAttendees: Set<String> = []

    let reminderOptions = [5, 10, 15, 30, 60, 120, 1440] // minutes
    let reminderLabels = ["5 min", "10 min", "15 min", "30 min", "1 hour", "2 hours", "1 day"]

    var body: some View {
        NavigationView {
            Form {
                Section("Event Details") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $description)
                    Picker("Category", selection: $category) {
                        ForEach(EventCategory.allCases, id: \.self) { cat in
                            HStack {
                                Circle()
                                    .fill(Color(hex: cat.color))
                                    .frame(width: 12, height: 12)
                                Text(cat.rawValue)
                            }
                            .tag(cat)
                        }
                    }
                }

                Section("Date & Time") {
                    Toggle("All Day", isOn: $isAllDay)

                    if isAllDay {
                        DatePicker("Date", selection: $startDate, displayedComponents: .date)
                    } else {
                        DatePicker("Start", selection: $startDate)
                        DatePicker("End", selection: $endDate)
                    }
                }

                Section("Recurrence") {
                    Picker("Repeat", selection: $recurrence) {
                        ForEach([RecurrenceType.none, .daily, .weekly, .monthly, .yearly], id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }

                    if recurrence != .none {
                        DatePicker("End Repeat", selection: $recurrenceEndDate, displayedComponents: .date)
                    }
                }

                Section("Location") {
                    TextField("Location", text: $location)
                }

                Section("Reminder") {
                    Toggle("Remind me", isOn: $reminderEnabled)

                    if reminderEnabled {
                        Picker("Remind before", selection: $reminderMinutes) {
                            ForEach(0..<reminderOptions.count, id: \.self) { index in
                                Text(reminderLabels[index]).tag(reminderOptions[index])
                            }
                        }
                    }
                }

                Section("Attendees") {
                    ForEach(familyMembers) { member in
                        HStack {
                            Circle()
                                .fill(Color(hex: member.profileColor))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Text(member.name.prefix(1))
                                        .foregroundColor(.white)
                                )

                            Text(member.name)

                            Spacer()

                            if selectedAttendees.contains(member.id) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedAttendees.contains(member.id) {
                                selectedAttendees.remove(member.id)
                            } else {
                                selectedAttendees.insert(member.id)
                            }
                        }
                    }
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                }
            }
            .navigationTitle("New Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveEvent()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }

    private func saveEvent() {
        guard let userId = authViewModel.currentUser?.id,
              let familyId = authViewModel.currentUser?.familyId else { return }

        Task {
            let success = await viewModel.createEvent(
                title: title,
                description: description,
                startDate: startDate,
                endDate: isAllDay ? Calendar.current.startOfDay(for: startDate.addingTimeInterval(86400)) : endDate,
                isAllDay: isAllDay,
                category: category,
                location: location.isEmpty ? nil : location,
                reminderMinutes: reminderEnabled ? reminderMinutes : nil,
                notes: notes.isEmpty ? nil : notes,
                recurrence: recurrence,
                recurrenceEndDate: recurrence != .none ? recurrenceEndDate : nil,
                attendeeIds: Array(selectedAttendees),
                familyId: familyId,
                userId: userId
            )

            if success {
                dismiss()
            }
        }
    }
}
