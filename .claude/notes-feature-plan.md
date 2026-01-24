# Google Keep-Like Notes Feature Implementation Plan

## Overview
Add a notes feature to SilvaHub following the existing MVVM architecture with Firestore backend.

## Data Model (`Models/Note.swift`)

```swift
struct Note: Identifiable, Codable {
    @DocumentID var id: String?
    var title: String
    var content: String
    var familyId: String
    var createdBy: String
    var createdByName: String
    var createdAt: Date
    var updatedAt: Date
    var color: String           // Hex color like "#FFEB3B"
    var isPinned: Bool
    var labels: [String]        // Tags/labels
    var isArchived: Bool
}

enum NoteColor: String, CaseIterable {
    case yellow = "#FFEB3B"
    case green = "#C8E6C9"
    case blue = "#BBDEFB"
    case purple = "#E1BEE7"
    case pink = "#F8BBD9"
    case orange = "#FFE0B2"
    case teal = "#B2DFDB"
    case white = "#FFFFFF"
}
```

## Firebase Service Additions

Add to `FirebaseService.swift`:
- Collection: `notes`
- Methods:
  - `createNote(note: Note)`
  - `updateNote(note: Note)`
  - `deleteNote(noteId: String)`
  - `getNotes(familyId: String)`
  - `observeNotes(familyId: String)` - real-time listener

## ViewModel (`ViewModels/NoteViewModel.swift`)

```swift
@MainActor
class NoteViewModel: ObservableObject {
    @Published var notes: [Note] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var searchText = ""
    @Published var selectedLabel: String?

    // Computed properties
    var pinnedNotes: [Note]
    var unpinnedNotes: [Note]
    var filteredNotes: [Note]

    // Methods
    func observeNotes(familyId: String)
    func createNote(...)
    func updateNote(...)
    func deleteNote(noteId: String)
    func togglePin(note: Note)
    func archiveNote(note: Note)
}
```

## View Structure (`Views/Notes/`)

### 1. NotesView.swift (Main view)
- Search bar at top
- Label filter chips
- Grid layout with pinned section at top
- FAB-style add button
- Pull to refresh

### 2. NoteCardView.swift (Grid item)
- Colored background based on note.color
- Title (bold, truncated)
- Content preview (2-3 lines)
- Pin indicator
- Tap to open detail

### 3. AddNoteView.swift (Modal sheet)
- Title text field
- Multi-line content editor
- Color picker (horizontal scroll)
- Label selector
- Save/Cancel buttons

### 4. NoteDetailView.swift (Full editor)
- Editable title
- Rich content area
- Color picker
- Labels
- Pin/Archive actions
- Delete option
- Share with family option

## Navigation Integration

Update `ContentView.swift` MainTabView:
```swift
TabView {
    CalendarView(...)
        .tabItem { Label("Calendar", systemImage: "calendar") }
    NotesView(...)
        .tabItem { Label("Notes", systemImage: "note.text") }
    FinanceView(...)
        .tabItem { Label("Finance", systemImage: "dollarsign.circle") }
    SettingsView(...)
        .tabItem { Label("Settings", systemImage: "gearshape") }
}
```

## Implementation Order

1. Create `Note.swift` model
2. Add Firebase methods to `FirebaseService.swift`
3. Create `NoteViewModel.swift`
4. Create `Views/Notes/` folder and views:
   - `NotesView.swift`
   - `NoteCardView.swift`
   - `AddNoteView.swift`
   - `NoteDetailView.swift`
5. Add Notes tab to `ContentView.swift`
6. Test and refine

## UI Design Notes

- Follow Google Keep's masonry grid style
- Use `LazyVGrid` with adaptive columns
- Soft rounded corners on cards
- Subtle shadows for depth
- Color-coded cards matching note.color
- Pin icon in top-right corner
- Smooth animations for add/delete

## Google Tasks Sync

Since Google Keep has no public API, notes sync with Google Tasks instead.

### New Services

1. `Services/GoogleTasksService.swift`
   - Fetches task lists and tasks from Google Tasks API
   - Base URL: `https://tasks.googleapis.com/tasks/v1`
   - Methods: `fetchTaskLists()`, `fetchTasks()`, `fetchAllTasks()`

2. `Services/NoteSyncService.swift`
   - Orchestrates sync between Google Tasks and Firestore
   - Imports tasks as notes with `syncSource: .googleTasks`
   - Preserves local-only fields (color, labels) during updates

### Note Model Additions

```swift
// Sync tracking fields
var googleTaskId: String?
var googleTaskListId: String?
var syncSource: NoteSyncSource  // .local or .googleTasks
var lastSyncedAt: Date?
```

### Auth Scope Addition

Added Tasks API scope to `GoogleAuthService.swift`:
```swift
private let tasksScope = "https://www.googleapis.com/auth/tasks.readonly"
```

### Sync UI

- Sync button in NotesView toolbar (shown when Google is linked)
- Notes from Google Tasks show a checkmark icon
- Completed tasks are imported as archived notes
