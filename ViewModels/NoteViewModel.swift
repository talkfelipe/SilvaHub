//
//  NoteViewModel.swift
//  SilvaHub
//
//  Note view model
//

import Foundation
import FirebaseFirestore
import Combine

@MainActor
class NoteViewModel: ObservableObject {
    @Published var notes: [Note] = []
    @Published var searchText = ""
    @Published var selectedLabel: String?
    @Published var selectedCategory: NoteCategory?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let firebaseService = FirebaseService.shared
    private var notesListener: ListenerRegistration?

    var pinnedNotes: [Note] {
        filteredNotes.filter { $0.isPinned }
    }

    var unpinnedNotes: [Note] {
        filteredNotes.filter { !$0.isPinned }
    }

    var filteredNotes: [Note] {
        var result = notes

        if !searchText.isEmpty {
            result = result.filter { note in
                note.title.localizedCaseInsensitiveContains(searchText) ||
                note.content.localizedCaseInsensitiveContains(searchText) ||
                note.checklistItems.contains { $0.text.localizedCaseInsensitiveContains(searchText) }
            }
        }

        if let label = selectedLabel {
            result = result.filter { $0.labels.contains(label) }
        }

        if let category = selectedCategory {
            result = result.filter { $0.category == category }
        }

        return result.sorted { note1, note2 in
            if note1.isPinned != note2.isPinned {
                return note1.isPinned
            }
            return note1.updatedAt > note2.updatedAt
        }
    }

    var allLabels: [String] {
        let labels = notes.flatMap { $0.labels }
        return Array(Set(labels)).sorted()
    }

    var usedCategories: [NoteCategory] {
        let categories = notes.map { $0.category }
        return Array(Set(categories)).sorted { $0.rawValue < $1.rawValue }
    }

    func observeNotes(familyId: String) {
        notesListener?.remove()
        notesListener = firebaseService.observeNotes(familyId: familyId) { [weak self] notes in
            self?.notes = notes
        }
    }

    func loadNotes(familyId: String) async {
        isLoading = true
        do {
            notes = try await firebaseService.getNotes(familyId: familyId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func createNote(
        title: String,
        content: String,
        noteType: NoteType,
        checklistItems: [ChecklistItem],
        category: NoteCategory,
        color: NoteColor,
        labels: [String],
        familyId: String,
        userId: String,
        userName: String
    ) async -> Bool {
        isLoading = true
        errorMessage = nil

        let note = Note(
            title: title,
            content: content,
            noteType: noteType,
            checklistItems: checklistItems,
            category: category,
            familyId: familyId,
            createdBy: userId,
            createdByName: userName,
            color: color,
            isPinned: false,
            isArchived: false,
            labels: labels,
            createdAt: Date(),
            updatedAt: Date()
        )

        do {
            _ = try await firebaseService.createNote(note)
            isLoading = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
            return false
        }
    }

    func updateNote(_ note: Note) async -> Bool {
        var updatedNote = note
        updatedNote.updatedAt = Date()

        do {
            try await firebaseService.updateNote(updatedNote)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func deleteNote(noteId: String) async -> Bool {
        do {
            try await firebaseService.deleteNote(noteId: noteId)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func togglePin(note: Note) async {
        var updatedNote = note
        updatedNote.isPinned.toggle()
        _ = await updateNote(updatedNote)
    }

    func archiveNote(note: Note) async {
        var updatedNote = note
        updatedNote.isArchived = true
        _ = await updateNote(updatedNote)
    }

    func toggleChecklistItem(note: Note, itemId: String) async {
        var updatedNote = note
        if let index = updatedNote.checklistItems.firstIndex(where: { $0.id == itemId }) {
            updatedNote.checklistItems[index].isCompleted.toggle()
            _ = await updateNote(updatedNote)
        }
    }

    deinit {
        notesListener?.remove()
    }
}
