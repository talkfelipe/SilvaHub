//
//  NoteDetailView.swift
//  SilvaHub
//
//  Note detail/edit view with checklist support
//

import SwiftUI

struct NoteDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: NoteViewModel

    let note: Note

    @State private var title: String
    @State private var content: String
    @State private var checklistItems: [ChecklistItem]
    @State private var newItemText = ""
    @State private var selectedCategory: NoteCategory
    @State private var selectedColor: NoteColor
    @State private var labels: [String]
    @State private var isPinned: Bool
    @State private var newLabel = ""
    @State private var showingLabelInput = false
    @State private var showingDeleteConfirmation = false
    @State private var hasChanges = false

    init(note: Note, viewModel: NoteViewModel) {
        self.note = note
        self._viewModel = ObservedObject(wrappedValue: viewModel)
        self._title = State(initialValue: note.title)
        self._content = State(initialValue: note.content)
        self._checklistItems = State(initialValue: note.checklistItems)
        self._selectedCategory = State(initialValue: note.category)
        self._selectedColor = State(initialValue: note.color)
        self._labels = State(initialValue: note.labels)
        self._isPinned = State(initialValue: note.isPinned)
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Category badge
                        HStack {
                            Image(systemName: selectedCategory.icon)
                                .font(.caption)
                            Text(selectedCategory.rawValue)
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.systemGray5))
                        .cornerRadius(8)

                        TextField("Title", text: $title)
                            .font(.title2)
                            .fontWeight(.semibold)
                            .onChange(of: title) { _, _ in hasChanges = true }

                        if note.noteType == .text {
                            // Text note content
                            ZStack(alignment: .topLeading) {
                                if content.isEmpty {
                                    Text("Note")
                                        .foregroundColor(.gray)
                                        .padding(.top, 8)
                                }
                                TextEditor(text: $content)
                                    .frame(minHeight: 200)
                                    .scrollContentBackground(.hidden)
                                    .onChange(of: content) { _, _ in hasChanges = true }
                            }
                        } else {
                            // Checklist items
                            VStack(spacing: 0) {
                                ForEach($checklistItems) { $item in
                                    ChecklistDetailItemRow(
                                        item: $item,
                                        onDelete: { deleteChecklistItem(item) },
                                        onChange: { hasChanges = true }
                                    )
                                }

                                // Add new item row
                                HStack {
                                    Image(systemName: "plus")
                                        .foregroundColor(.gray)
                                        .frame(width: 24)

                                    TextField("Add item", text: $newItemText)
                                        .onSubmit {
                                            addChecklistItem()
                                        }
                                }
                                .padding(.vertical, 8)

                                // Progress indicator
                                if !checklistItems.isEmpty {
                                    HStack {
                                        Text("\(note.completedItemsCount)/\(note.totalItemsCount) completed")
                                            .font(.caption)
                                            .foregroundColor(.secondary)

                                        Spacer()

                                        if checklistItems.contains(where: { $0.isCompleted }) {
                                            Button("Clear completed") {
                                                clearCompletedItems()
                                            }
                                            .font(.caption)
                                        }
                                    }
                                    .padding(.top, 8)
                                }
                            }
                        }

                        // Category picker
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(NoteCategory.allCases, id: \.self) { category in
                                        CategoryPickerChip(
                                            category: category,
                                            isSelected: selectedCategory == category,
                                            action: {
                                                selectedCategory = category
                                                hasChanges = true
                                            }
                                        )
                                    }
                                }
                            }
                        }

                        // Labels section
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Labels")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)

                                Spacer()

                                Button(action: { showingLabelInput.toggle() }) {
                                    Image(systemName: showingLabelInput ? "minus.circle" : "plus.circle")
                                        .foregroundColor(.blue)
                                }
                            }

                            if showingLabelInput {
                                HStack {
                                    TextField("New label", text: $newLabel)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())

                                    Button("Add") {
                                        addLabel()
                                    }
                                    .disabled(newLabel.isEmpty)
                                }
                            }

                            if !labels.isEmpty {
                                FlowLayout(spacing: 8) {
                                    ForEach(labels, id: \.self) { label in
                                        HStack(spacing: 4) {
                                            Text(label)
                                                .font(.caption)
                                            Button(action: { removeLabel(label) }) {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.caption)
                                            }
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color(.systemGray5))
                                        .cornerRadius(12)
                                    }
                                }
                            }
                        }

                        // Color picker
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Color")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(NoteColor.allCases, id: \.self) { color in
                                        Circle()
                                            .fill(Color(hex: color.rawValue))
                                            .frame(width: 40, height: 40)
                                            .overlay(
                                                Circle()
                                                    .stroke(color == selectedColor ? Color.blue : Color(.systemGray4), lineWidth: color == selectedColor ? 3 : 1)
                                            )
                                            .onTapGesture {
                                                selectedColor = color
                                                hasChanges = true
                                            }
                                    }
                                }
                            }
                        }

                        // Metadata
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Created by \(note.createdByName)")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            Text("Last edited \(note.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 8)
                    }
                    .padding()
                }
                .background(Color(hex: selectedColor.rawValue))

                // Bottom toolbar
                HStack {
                    Button(action: togglePin) {
                        Image(systemName: isPinned ? "pin.slash.fill" : "pin.fill")
                    }

                    Spacer()

                    Button(action: archiveNote) {
                        Image(systemName: "archivebox")
                    }

                    Spacer()

                    Button(action: { showingDeleteConfirmation = true }) {
                        Image(systemName: "trash")
                            .foregroundColor(.red)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        if hasChanges {
                            saveNote()
                        }
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    if hasChanges {
                        Button("Save") {
                            saveNote()
                        }
                    }
                }
            }
            .alert("Delete Note", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteNote()
                }
            } message: {
                Text("Are you sure you want to delete this note?")
            }
        }
    }

    private func addChecklistItem() {
        let trimmed = newItemText.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            checklistItems.append(ChecklistItem(text: trimmed))
            newItemText = ""
            hasChanges = true
        }
    }

    private func deleteChecklistItem(_ item: ChecklistItem) {
        checklistItems.removeAll { $0.id == item.id }
        hasChanges = true
    }

    private func clearCompletedItems() {
        checklistItems.removeAll { $0.isCompleted }
        hasChanges = true
    }

    private func addLabel() {
        let trimmed = newLabel.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty && !labels.contains(trimmed) {
            labels.append(trimmed)
            newLabel = ""
            hasChanges = true
        }
    }

    private func removeLabel(_ label: String) {
        labels.removeAll { $0 == label }
        hasChanges = true
    }

    private func togglePin() {
        isPinned.toggle()
        hasChanges = true
    }

    private func saveNote() {
        var updatedNote = note
        updatedNote.title = title
        updatedNote.content = content
        updatedNote.checklistItems = checklistItems
        updatedNote.category = selectedCategory
        updatedNote.color = selectedColor
        updatedNote.labels = labels
        updatedNote.isPinned = isPinned

        Task {
            _ = await viewModel.updateNote(updatedNote)
            hasChanges = false
        }
    }

    private func archiveNote() {
        Task {
            await viewModel.archiveNote(note: note)
            dismiss()
        }
    }

    private func deleteNote() {
        guard let noteId = note.id else { return }

        Task {
            let success = await viewModel.deleteNote(noteId: noteId)
            if success {
                dismiss()
            }
        }
    }
}

struct ChecklistDetailItemRow: View {
    @Binding var item: ChecklistItem
    let onDelete: () -> Void
    let onChange: () -> Void

    var body: some View {
        HStack {
            Button(action: {
                item.isCompleted.toggle()
                onChange()
            }) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(item.isCompleted ? .green : .gray)
                    .frame(width: 24)
            }

            TextField("Item", text: $item.text)
                .strikethrough(item.isCompleted)
                .foregroundColor(item.isCompleted ? .gray : .primary)
                .onChange(of: item.text) { _, _ in onChange() }

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
        }
        .padding(.vertical, 8)
    }
}
