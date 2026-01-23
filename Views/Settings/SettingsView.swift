//
//  SettingsView.swift
//  SilvaHub
//
//  Settings and family management view
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var familyViewModel = FamilyViewModel()
    @ObservedObject var calendarViewModel: CalendarViewModel
    @State private var showingFamilySetup = false
    @State private var showingProfileEdit = false

    var body: some View {
        NavigationView {
            List {
                Section("Profile") {
                    HStack {
                        if let user = authViewModel.currentUser {
                            Circle()
                                .fill(Color(hex: user.profileColor))
                                .frame(width: 50, height: 50)
                                .overlay(
                                    Text(user.name.prefix(1))
                                        .font(.title2)
                                        .foregroundColor(.white)
                                )

                            VStack(alignment: .leading) {
                                Text(user.name)
                                    .font(.headline)
                                Text(user.email)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.leading, 8)
                        }
                    }

                    Button("Edit Profile") {
                        showingProfileEdit = true
                    }
                }

                Section("Family") {
                    if authViewModel.currentUser?.familyId == nil {
                        Button("Set Up Family") {
                            showingFamilySetup = true
                        }
                    } else {
                        if let family = familyViewModel.family {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(family.name)
                                    .font(.headline)

                                HStack {
                                    Text("Invite Code:")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Text(family.inviteCode)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .textSelection(.enabled)
                                    Button(action: {
                                        UIPasteboard.general.string = family.inviteCode
                                    }) {
                                        Image(systemName: "doc.on.doc")
                                            .font(.caption)
                                    }
                                }
                            }
                        }

                        NavigationLink("Family Members (\(familyViewModel.familyMembers.count))") {
                            FamilyMembersView(members: familyViewModel.familyMembers)
                        }
                    }
                }

                Section("Google Calendar") {
                    NavigationLink {
                        GoogleCalendarSettingsView(calendarViewModel: calendarViewModel)
                    } label: {
                        HStack {
                            Image(systemName: "calendar.badge.clock")
                                .foregroundColor(.blue)
                            VStack(alignment: .leading) {
                                Text("Google Calendar")
                                if authViewModel.isGoogleLinked {
                                    Text("Connected")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                } else {
                                    Text("Not connected")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }

                Section("Notifications") {
                    NavigationLink("Notification Settings") {
                        NotificationSettingsView()
                    }
                }

                Section {
                    Button("Sign Out", role: .destructive) {
                        authViewModel.signOut()
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingFamilySetup) {
                FamilySetupView(familyViewModel: familyViewModel)
            }
            .sheet(isPresented: $showingProfileEdit) {
                ProfileEditView()
            }
            .task {
                if let familyId = authViewModel.currentUser?.familyId {
                    await familyViewModel.loadFamilyMembers(familyId: familyId)
                }
            }
        }
    }
}

struct FamilySetupView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var familyViewModel: FamilyViewModel

    @State private var setupMode: SetupMode = .choose
    @State private var familyName = ""
    @State private var inviteCode = ""

    enum SetupMode {
        case choose
        case create
        case join
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if setupMode == .choose {
                    VStack(spacing: 20) {
                        Text("Set Up Your Family")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("Create a new family or join an existing one using an invite code")
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            Button(action: {
                                setupMode = .create
                            }) {
                                Label("Create New Family", systemImage: "plus.circle.fill")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }

                            Button(action: {
                                setupMode = .join
                            }) {
                                Label("Join Existing Family", systemImage: "person.2.fill")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.green)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal)
                    }
                } else if setupMode == .create {
                    VStack(spacing: 20) {
                        Text("Create Your Family")
                            .font(.title2)
                            .fontWeight(.bold)

                        TextField("Family Name", text: $familyName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .padding(.horizontal)

                        Button(action: {
                            createFamily()
                        }) {
                            if familyViewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue)
                                    .cornerRadius(10)
                            } else {
                                Text("Create Family")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(familyName.isEmpty ? Color.gray : Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal)
                        .disabled(familyName.isEmpty || familyViewModel.isLoading)

                        Button("Back") {
                            setupMode = .choose
                        }
                    }
                } else {
                    VStack(spacing: 20) {
                        Text("Join a Family")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("Enter the invite code shared by your family member")
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)

                        TextField("Invite Code", text: $inviteCode)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .autocapitalization(.allCharacters)
                            .padding(.horizontal)

                        if let errorMessage = familyViewModel.errorMessage {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                        }

                        Button(action: {
                            joinFamily()
                        }) {
                            if familyViewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.green)
                                    .cornerRadius(10)
                            } else {
                                Text("Join Family")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(inviteCode.isEmpty ? Color.gray : Color.green)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal)
                        .disabled(inviteCode.isEmpty || familyViewModel.isLoading)

                        Button("Back") {
                            setupMode = .choose
                        }
                    }
                }

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func createFamily() {
        guard let userId = authViewModel.currentUser?.id else { return }

        Task {
            if let familyId = await familyViewModel.createFamily(name: familyName, userId: userId) {
                var updatedUser = authViewModel.currentUser
                updatedUser?.familyId = familyId
                authViewModel.currentUser = updatedUser

                if let user = updatedUser {
                    try? await FirebaseService.shared.updateUser(user)
                }

                dismiss()
            }
        }
    }

    private func joinFamily() {
        guard let userId = authViewModel.currentUser?.id else { return }

        Task {
            if let familyId = await familyViewModel.joinFamily(userId: userId, inviteCode: inviteCode) {
                var updatedUser = authViewModel.currentUser
                updatedUser?.familyId = familyId
                authViewModel.currentUser = updatedUser

                if let user = updatedUser {
                    try? await FirebaseService.shared.updateUser(user)
                }

                dismiss()
            }
        }
    }
}

struct FamilyMembersView: View {
    let members: [FamilyMember]

    var body: some View {
        List(members) { member in
            HStack {
                Circle()
                    .fill(Color(hex: member.profileColor))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text(member.name.prefix(1))
                            .foregroundColor(.white)
                    )

                VStack(alignment: .leading) {
                    Text(member.name)
                        .font(.headline)
                    Text(member.email)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Family Members")
    }
}

struct ProfileEditView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var name = ""

    var body: some View {
        NavigationView {
            Form {
                Section("Name") {
                    TextField("Name", text: $name)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveProfile()
                    }
                    .disabled(name.isEmpty)
                }
            }
            .onAppear {
                name = authViewModel.currentUser?.name ?? ""
            }
        }
    }

    private func saveProfile() {
        Task {
            await authViewModel.updateUserProfile(name: name)
            dismiss()
        }
    }
}

struct NotificationSettingsView: View {
    @State private var eventReminders = true
    @State private var budgetAlerts = true
    @State private var newComments = true

    var body: some View {
        Form {
            Section("Calendar") {
                Toggle("Event Reminders", isOn: $eventReminders)
                Toggle("New Comments", isOn: $newComments)
            }

            Section("Finance") {
                Toggle("Budget Alerts", isOn: $budgetAlerts)
            }

            Section {
                Text("Note: You must allow notifications in iOS Settings for these to work.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Notifications")
    }
}
