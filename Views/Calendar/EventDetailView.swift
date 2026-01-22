//
//  EventDetailView.swift
//  SilvaHub
//
//  Event detail and comments view
//

import SwiftUI

struct EventDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    let event: CalendarEvent
    @ObservedObject var viewModel: CalendarViewModel
    let familyMembers: [FamilyMember]

    @State private var showingDeleteAlert = false
    @State private var comments: [EventComment] = []
    @State private var newComment = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Circle()
                                .fill(Color(hex: event.category.color))
                                .frame(width: 12, height: 12)
                            Text(event.category.rawValue)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Text(event.title)
                            .font(.title2)
                            .fontWeight(.bold)

                        if !event.description.isEmpty {
                            Text(event.description)
                                .foregroundColor(.secondary)
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 12) {
                        DetailRow(icon: "calendar", text: dateString)
                        DetailRow(icon: "clock", text: timeString)

                        if let location = event.location, !location.isEmpty {
                            DetailRow(icon: "location", text: location)
                        }

                        if event.recurrence != .none {
                            DetailRow(icon: "repeat", text: "Repeats \(event.recurrence.rawValue)")
                        }

                        if let reminderMinutes = event.reminderMinutes {
                            DetailRow(icon: "bell", text: "Reminder \(reminderText(minutes: reminderMinutes))")
                        }
                    }

                    if !event.attendeeIds.isEmpty {
                        Divider()

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Attendees")
                                .font(.headline)

                            ForEach(attendees, id: \.id) { member in
                                HStack {
                                    Circle()
                                        .fill(Color(hex: member.profileColor))
                                        .frame(width: 32, height: 32)
                                        .overlay(
                                            Text(member.name.prefix(1))
                                                .foregroundColor(.white)
                                        )
                                    Text(member.name)
                                }
                            }
                        }
                    }

                    if let notes = event.notes, !notes.isEmpty {
                        Divider()

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Notes")
                                .font(.headline)
                            Text(notes)
                                .foregroundColor(.secondary)
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Comments")
                            .font(.headline)

                        ForEach(comments) { comment in
                            CommentRow(comment: comment, familyMembers: familyMembers)
                        }

                        HStack {
                            TextField("Add a comment...", text: $newComment)
                                .textFieldStyle(RoundedBorderTextFieldStyle())

                            Button(action: addComment) {
                                Image(systemName: "paperplane.fill")
                                    .foregroundColor(.blue)
                            }
                            .disabled(newComment.isEmpty)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Event Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(role: .destructive, action: {
                            showingDeleteAlert = true
                        }) {
                            Label("Delete Event", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .alert("Delete Event", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteEvent()
                }
            } message: {
                Text("Are you sure you want to delete this event?")
            }
            .task {
                await loadComments()
            }
        }
    }

    private var dateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        return formatter.string(from: event.startDate)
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

    private func reminderText(minutes: Int) -> String {
        if minutes < 60 {
            return "\(minutes) min before"
        } else if minutes < 1440 {
            return "\(minutes / 60) hour(s) before"
        } else {
            return "\(minutes / 1440) day(s) before"
        }
    }

    private var attendees: [FamilyMember] {
        familyMembers.filter { event.attendeeIds.contains($0.id) }
    }

    private func loadComments() async {
        guard let eventId = event.id else { return }
        do {
            comments = try await FirebaseService.shared.getEventComments(eventId: eventId)
        } catch {
            print("Error loading comments: \(error)")
        }
    }

    private func addComment() {
        guard let eventId = event.id,
              let userId = authViewModel.currentUser?.id,
              let userName = authViewModel.currentUser?.name else { return }

        let comment = EventComment(
            eventId: eventId,
            userId: userId,
            userName: userName,
            comment: newComment,
            createdAt: Date()
        )

        Task {
            do {
                try await FirebaseService.shared.addEventComment(comment)
                newComment = ""
                await loadComments()
            } catch {
                print("Error adding comment: \(error)")
            }
        }
    }

    private func deleteEvent() {
        guard let eventId = event.id else { return }
        Task {
            let success = await viewModel.deleteEvent(eventId: eventId)
            if success {
                dismiss()
            }
        }
    }
}

struct DetailRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 24)
            Text(text)
        }
    }
}

struct CommentRow: View {
    let comment: EventComment
    let familyMembers: [FamilyMember]

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if let member = familyMembers.first(where: { $0.id == comment.userId }) {
                Circle()
                    .fill(Color(hex: member.profileColor))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Text(member.name.prefix(1))
                            .font(.caption)
                            .foregroundColor(.white)
                    )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(comment.userName)
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Text(comment.createdAt, style: .relative)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(comment.comment)
                    .font(.body)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}
