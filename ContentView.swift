//
//  ContentView.swift
//  SilvaHub
//
//  Main navigation view
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        Group {
            if authViewModel.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var calendarViewModel = CalendarViewModel()
    @StateObject private var financeViewModel = FinanceViewModel()
    @StateObject private var familyViewModel = FamilyViewModel()
    @StateObject private var noteViewModel = NoteViewModel()

    var body: some View {
        TabView {
            CalendarView(viewModel: calendarViewModel, familyViewModel: familyViewModel)
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }

            NotesView(viewModel: noteViewModel)
                .tabItem {
                    Label("Notes", systemImage: "note.text")
                }

            FinanceView(viewModel: financeViewModel)
                .tabItem {
                    Label("Finance", systemImage: "dollarsign.circle")
                }

            SettingsView(calendarViewModel: calendarViewModel, familyViewModel: familyViewModel)
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
        .task(id: authViewModel.currentUser?.familyId) {
            // Preload data for all tabs when familyId becomes available
            if let familyId = authViewModel.currentUser?.familyId,
               let userId = authViewModel.currentUser?.id {
                calendarViewModel.observeEvents(familyId: familyId, currentUserId: userId)
                noteViewModel.observeNotes(familyId: familyId)
                financeViewModel.observeTransactions(familyId: familyId)
                await financeViewModel.loadMonthData(familyId: familyId)
                await familyViewModel.loadFamilyMembers(familyId: familyId)
            }
        }
    }
}
