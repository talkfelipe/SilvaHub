//
//  AddNoteView.swift
//  SilvaHub
//
//  Add new note or checklist view
//

import SwiftUI

struct AddNoteView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: NoteViewModel

    let noteType: NoteType

    @State private var title = ""
    @State private var content = ""
    @State private var checklistItems: [ChecklistItem] = []
    @State private var newItemText = ""
    @State private var selectedCategory: NoteCategory = .general
    @State private var selectedColor: NoteColor = .white
    @State private var labels: [String] = []
    @State private var newLabel = ""
    @State private var showingLabelInput = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        TextField("Title", text: $title)
                            .font(.title2)
                            .fontWeight(.semibold)

                        if noteType == .text {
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
                            }
                        } else {
                            // Checklist items
                            VStack(spacing: 0) {
                                ForEach($checklistItems) { $item in
                                    ChecklistItemRow(
                                        item: $item,
                                        onDelete: { deleteItem(item) }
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
                                            action: { selectedCategory = category }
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
                                            }
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
                .background(Color(hex: selectedColor.rawValue))
            }
            .navigationTitle(noteType == .checklist ? "New Checklist" : "New Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveNote()
                    }
                    .disabled(title.isEmpty && content.isEmpty && checklistItems.isEmpty)
                }
            }
        }
    }

    private func addChecklistItem() {
        let trimmed = newItemText.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            checklistItems.append(ChecklistItem(text: trimmed))
            newItemText = ""
        }
    }

    private func deleteItem(_ item: ChecklistItem) {
        checklistItems.removeAll { $0.id == item.id }
    }

    private func addLabel() {
        let trimmed = newLabel.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty && !labels.contains(trimmed) {
            labels.append(trimmed)
            newLabel = ""
        }
    }

    private func removeLabel(_ label: String) {
        labels.removeAll { $0 == label }
    }

    private func saveNote() {
        guard let userId = authViewModel.currentUser?.id,
              let familyId = authViewModel.currentUser?.familyId,
              let userName = authViewModel.currentUser?.name else { return }

        Task {
            let success = await viewModel.createNote(
                title: title,
                content: content,
                noteType: noteType,
                checklistItems: checklistItems,
                category: selectedCategory,
                color: selectedColor,
                labels: labels,
                familyId: familyId,
                userId: userId,
                userName: userName
            )

            if success {
                dismiss()
            }
        }
    }
}

struct ChecklistItemRow: View {
    @Binding var item: ChecklistItem
    let onDelete: () -> Void

    var body: some View {
        HStack {
            Button(action: { item.isCompleted.toggle() }) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(item.isCompleted ? .green : .gray)
                    .frame(width: 24)
            }

            TextField("Item", text: $item.text)
                .strikethrough(item.isCompleted)
                .foregroundColor(item.isCompleted ? .gray : .primary)

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
        }
        .padding(.vertical, 8)
    }
}

struct CategoryPickerChip: View {
    let category: NoteCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: category.icon)
                    .font(.caption)
                Text(category.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.blue : Color(.systemGray5))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(8)
        }
    }
}

// Simple flow layout for labels
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.width ?? 0, subviews: subviews, spacing: spacing)
        return CGSize(width: proposal.width ?? 0, height: result.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x,
                                       y: bounds.minY + result.positions[index].y),
                          proposal: .unspecified)
        }
    }

    struct FlowResult {
        var positions: [CGPoint] = []
        var height: CGFloat = 0

        init(in width: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var rowHeight: CGFloat = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                if x + size.width > width && x > 0 {
                    x = 0
                    y += rowHeight + spacing
                    rowHeight = 0
                }
                positions.append(CGPoint(x: x, y: y))
                rowHeight = max(rowHeight, size.height)
                x += size.width + spacing
            }
            height = y + rowHeight
        }
    }
}
