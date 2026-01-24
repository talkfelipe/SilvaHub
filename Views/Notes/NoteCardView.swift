//
//  NoteCardView.swift
//  SilvaHub
//
//  Grid card view for a single note with checklist support
//

import SwiftUI

struct NoteCardView: View {
    let note: Note
    @ObservedObject var viewModel: NoteViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header with title and icons
            HStack {
                if !note.title.isEmpty {
                    Text(note.title)
                        .font(.headline)
                        .lineLimit(1)
                }

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: note.category.icon)
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    if note.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            // Content based on note type
            if note.noteType == .checklist {
                // Checklist preview
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(note.checklistItems.prefix(4)) { item in
                        HStack(spacing: 6) {
                            Button(action: {
                                Task {
                                    await viewModel.toggleChecklistItem(note: note, itemId: item.id)
                                }
                            }) {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.caption)
                                    .foregroundColor(item.isCompleted ? .green : .gray)
                            }
                            .buttonStyle(PlainButtonStyle())

                            Text(item.text)
                                .font(.caption)
                                .foregroundColor(item.isCompleted ? .secondary : .primary)
                                .strikethrough(item.isCompleted)
                                .lineLimit(1)
                        }
                    }

                    if note.checklistItems.count > 4 {
                        Text("+\(note.checklistItems.count - 4) more")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                // Progress bar
                if !note.checklistItems.isEmpty {
                    VStack(spacing: 2) {
                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(Color(.systemGray4))
                                    .frame(height: 4)
                                    .cornerRadius(2)

                                Rectangle()
                                    .fill(note.isChecklistComplete ? Color.green : Color.blue)
                                    .frame(width: geometry.size.width * CGFloat(note.completedItemsCount) / CGFloat(max(note.totalItemsCount, 1)), height: 4)
                                    .cornerRadius(2)
                            }
                        }
                        .frame(height: 4)

                        Text("\(note.completedItemsCount)/\(note.totalItemsCount)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            } else {
                // Text note content
                if !note.content.isEmpty {
                    Text(note.content)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(6)
                        .multilineTextAlignment(.leading)
                }
            }

            Spacer(minLength: 0)

            // Labels
            if !note.labels.isEmpty {
                HStack(spacing: 4) {
                    ForEach(note.labels.prefix(2), id: \.self) { label in
                        Text(label)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(.systemGray5))
                            .cornerRadius(4)
                    }

                    if note.labels.count > 2 {
                        Text("+\(note.labels.count - 2)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(12)
        .frame(minHeight: 100)
        .background(Color(hex: note.color.rawValue))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.systemGray4), lineWidth: 1)
        )
    }
}
