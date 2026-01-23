//
//  GoogleCalendarSettingsView.swift
//  SilvaHub
//
//  Google Calendar sync settings and management
//

import SwiftUI

struct GoogleCalendarSettingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var calendarViewModel: CalendarViewModel
    @State private var showingDisconnectAlert = false

    private var rootViewController: UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?.rootViewController
    }

    private var hasFamilyId: Bool {
        authViewModel.currentUser?.familyId != nil
    }

    var body: some View {
        List {
            // Connection Status Section
            Section {
                if authViewModel.isGoogleLinked {
                    connectedView
                } else {
                    notConnectedView
                }
            } header: {
                Text("Connection Status")
            }

            // Sync Section (only visible when connected)
            if authViewModel.isGoogleLinked {
                Section {
                    syncStatusView

                    Button(action: {
                        performSync()
                    }) {
                        HStack {
                            if calendarViewModel.isSyncing {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                            }
                            Text("Sync Now")
                        }
                    }
                    .disabled(calendarViewModel.isSyncing || !hasFamilyId)
                } header: {
                    Text("Sync")
                } footer: {
                    if !hasFamilyId {
                        Text("You need to create or join a family before syncing your calendar.")
                            .foregroundColor(.orange)
                    } else {
                        Text("Events from your Google Calendar will be imported to SilvaHub.")
                    }
                }

                // Disconnect Section
                Section {
                    Button(role: .destructive, action: {
                        showingDisconnectAlert = true
                    }) {
                        HStack {
                            Image(systemName: "xmark.circle")
                            Text("Disconnect Google Calendar")
                        }
                    }
                } footer: {
                    Text("Disconnecting will stop syncing events from Google Calendar. Events already synced will remain.")
                }
            }
        }
        .navigationTitle("Google Calendar")
        .alert("Disconnect Google Calendar?", isPresented: $showingDisconnectAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Disconnect", role: .destructive) {
                Task {
                    await authViewModel.unlinkGoogleAccount()
                }
            }
        } message: {
            Text("You will no longer sync events from Google Calendar. Events already synced will remain in SilvaHub.")
        }
    }

    // MARK: - Connected View

    private var connectedView: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.title2)

            VStack(alignment: .leading, spacing: 4) {
                Text("Connected")
                    .font(.headline)
                if let email = authViewModel.googleEmail {
                    Text(email)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()
        }
    }

    // MARK: - Not Connected View

    private var notConnectedView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.gray)
                    .font(.title2)
                Text("Not Connected")
                    .font(.headline)
            }

            Text("Connect your Google account to sync your Google Calendar events to SilvaHub.")
                .font(.caption)
                .foregroundColor(.secondary)

            Button(action: {
                if let vc = rootViewController {
                    Task {
                        await authViewModel.linkGoogleAccount(presentingViewController: vc)
                    }
                }
            }) {
                HStack {
                    Image(systemName: "g.circle.fill")
                    Text("Connect Google Calendar")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(authViewModel.isLoading)
        }
        .padding(.vertical, 8)
    }

    // MARK: - Sync Status View

    private var syncStatusView: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let lastSync = authViewModel.currentUser?.lastGoogleSyncAt ?? calendarViewModel.lastSyncDate {
                HStack {
                    Text("Last synced")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(lastSync, style: .relative)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Never synced")
                    .foregroundColor(.secondary)
            }

            if let error = calendarViewModel.syncError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }

    // MARK: - Perform Sync

    private func performSync() {
        guard let userId = authViewModel.currentUser?.id,
              let familyId = authViewModel.currentUser?.familyId else {
            return
        }

        Task {
            await calendarViewModel.syncWithGoogleCalendar(userId: userId, familyId: familyId)

            // Update last sync time on user
            if var user = authViewModel.currentUser {
                user.lastGoogleSyncAt = Date()
                try? await FirebaseService.shared.updateUser(user)
            }
        }
    }
}
