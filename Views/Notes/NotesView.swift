//
//  NotesView.swift
//  SilvaHub
//
//  Main notes view with grid layout
//

import SwiftUI

struct NotesView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: NoteViewModel
    @State private var showingAddNote = false
    @State private var showingAddChecklist = false
    @State private var selectedNote: Note?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationView {
            ZStack {
                ScrollView {
                    VStack(spacing: 0) {
                        // Search bar
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.gray)
                            TextField("Search notes", text: $viewModel.searchText)
                        }
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                        .padding()

                        // Category filter
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                CategoryChip(
                                    category: nil,
                                    isSelected: viewModel.selectedCategory == nil,
                                    action: { viewModel.selectedCategory = nil }
                                )

                                ForEach(NoteCategory.allCases, id: \.self) { category in
                                    CategoryChip(
                                        category: category,
                                        isSelected: viewModel.selectedCategory == category,
                                        action: { viewModel.selectedCategory = category }
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                        .padding(.bottom, 8)

                        // Labels filter
                        if !viewModel.allLabels.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    LabelChip(
                                        label: "All Labels",
                                        isSelected: viewModel.selectedLabel == nil,
                                        action: { viewModel.selectedLabel = nil }
                                    )

                                    ForEach(viewModel.allLabels, id: \.self) { label in
                                        LabelChip(
                                            label: label,
                                            isSelected: viewModel.selectedLabel == label,
                                            action: { viewModel.selectedLabel = label }
                                        )
                                    }
                                }
                                .padding(.horizontal)
                            }
                            .padding(.bottom)
                        }

                        if viewModel.isLoading {
                            ProgressView()
                                .padding(.top, 50)
                        } else if viewModel.filteredNotes.isEmpty {
                            VStack {
                                Image(systemName: "note.text")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray)
                                    .padding()
                                Text("No notes yet")
                                    .foregroundColor(.gray)
                                Text("Tap + to add your first note")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            .padding(.top, 50)
                        } else {
                            // Pinned notes section
                            if !viewModel.pinnedNotes.isEmpty {
                                VStack(alignment: .leading) {
                                    Text("PINNED")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)
                                        .padding(.horizontal)

                                    LazyVGrid(columns: columns, spacing: 12) {
                                        ForEach(viewModel.pinnedNotes) { note in
                                            NoteCardView(note: note, viewModel: viewModel)
                                                .onTapGesture {
                                                    selectedNote = note
                                                }
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                                .padding(.bottom)
                            }

                            // Other notes section
                            if !viewModel.unpinnedNotes.isEmpty {
                                VStack(alignment: .leading) {
                                    if !viewModel.pinnedNotes.isEmpty {
                                        Text("OTHERS")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.secondary)
                                            .padding(.horizontal)
                                    }

                                    LazyVGrid(columns: columns, spacing: 12) {
                                        ForEach(viewModel.unpinnedNotes) { note in
                                            NoteCardView(note: note, viewModel: viewModel)
                                                .onTapGesture {
                                                    selectedNote = note
                                                }
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 80)
                }

                // FAB buttons
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        VStack(spacing: 12) {
                            // Checklist button
                            Button(action: { showingAddChecklist = true }) {
                                Image(systemName: "checklist")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .frame(width: 48, height: 48)
                                    .background(Color.green)
                                    .clipShape(Circle())
                                    .shadow(radius: 4)
                            }

                            // Note button
                            Button(action: { showingAddNote = true }) {
                                Image(systemName: "plus")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .frame(width: 56, height: 56)
                                    .background(Color.blue)
                                    .clipShape(Circle())
                                    .shadow(radius: 4)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Notes")
            .sheet(isPresented: $showingAddNote) {
                AddNoteView(viewModel: viewModel, noteType: .text)
            }
            .sheet(isPresented: $showingAddChecklist) {
                AddNoteView(viewModel: viewModel, noteType: .checklist)
            }
            .sheet(item: $selectedNote) { note in
                NoteDetailView(note: note, viewModel: viewModel)
            }
        }
    }
}

struct CategoryChip: View {
    let category: NoteCategory?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: category?.icon ?? "square.grid.2x2")
                    .font(.caption)
                Text(category?.rawValue ?? "All")
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.blue : Color(.systemGray5))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(16)
        }
    }
}

struct LabelChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
    }
}
