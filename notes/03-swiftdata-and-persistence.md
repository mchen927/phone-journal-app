# 03 - SwiftData and Persistence

## The Problem: Apps Forget Everything

When you close an app, everything in memory (variables, arrays, objects) is destroyed. If you create a journal entry, close the app, and reopen it -- the entry is gone. We need a way to **persist** (save permanently) data to disk so it survives app restarts.

---

## What is SwiftData?

SwiftData is Apple's data persistence framework, introduced in iOS 17 (2023). It's a Swift-native wrapper around Core Data, which is itself a wrapper around SQLite.

**The layering:**

```
Your Swift code
    ↓
SwiftData (friendly Swift API with @Model, @Query, etc.)
    ↓
Core Data (Apple's older, more complex object graph framework)
    ↓
SQLite (a tiny, fast, file-based relational database)
    ↓
A single file on disk (default.store in your app's sandbox)
```

You interact with SwiftData using normal Swift classes and properties. SwiftData handles all the SQL, file I/O, and syncing behind the scenes.

---

## Defining a Model

A **model** is a Swift class that represents a thing you want to save. For us, that's a journal entry.

```swift
import Foundation
import SwiftData

@Model                                          // 1
class JournalEntry {
    var id: UUID                                // 2
    var createdAt: Date                         // 3
    var transcription: String                   // 4
    var audioFileName: String                   // 5
    var duration: TimeInterval                  // 6
    var isTranscribed: Bool                     // 7

    init(                                       // 8
        transcription: String = "",
        audioFileName: String,
        duration: TimeInterval = 0
    ) {
        self.id = UUID()
        self.createdAt = Date()
        self.transcription = transcription
        self.audioFileName = audioFileName
        self.duration = duration
        self.isTranscribed = false
    }
}
```

**Line by line:**

1. `@Model` -- this macro tells SwiftData: "this class is a database entity. Track all its properties and persist them." Behind the scenes, SwiftData generates code to map each property to a database column.

2. `var id: UUID` -- a universally unique identifier. UUID is a 128-bit random ID like `550e8400-e29b-41d4-a716-446655440000`. Every entry gets a unique one so we can tell them apart. We also use this as the audio filename.

3. `var createdAt: Date` -- when the recording started. `Date()` with no arguments gives you the current date and time. This is auto-captured -- the user never types a date.

4. `var transcription: String` -- the text version of what the user said. Starts empty, gets filled after transcription completes.

5. `var audioFileName: String` -- the name of the `.m4a` audio file on disk. We store just the name (not the full path) because the full path can change between app launches on iOS.

6. `var duration: TimeInterval` -- how long the recording was, in seconds. `TimeInterval` is just a type alias for `Double`. A 30-second recording has duration `30.0`.

7. `var isTranscribed: Bool` -- tracks whether transcription is complete. When you stop recording, the entry is saved immediately (so it appears in the feed), but transcription happens in the background. This flag tells the UI whether to show "Transcribing..." or the actual text.

8. `init(...)` -- the initializer (constructor). Called when creating a new entry. Notice `id` and `createdAt` are set automatically inside the init -- the caller doesn't pass them. Default parameter values (`= ""`, `= 0`) let you omit them when calling.

---

## Setting Up the Database

In the app's entry point, you register the model with SwiftData:

```swift
@main
struct PhoneJournalApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: JournalEntry.self)    // this line
    }
}
```

`.modelContainer(for: JournalEntry.self)` does three things:
1. Creates a SQLite database file if one doesn't exist yet
2. Creates the table schema (columns) matching `JournalEntry`'s properties
3. Makes the database available to every view via the SwiftUI environment

You only do this once, at the top level. Every view in the app can then read/write data.

---

## CRUD Operations (Create, Read, Update, Delete)

### Create -- Saving a New Entry

```swift
struct RecordingView: View {
    @Environment(\.modelContext) private var modelContext  // 1

    func saveEntry() {
        let entry = JournalEntry(                         // 2
            audioFileName: "my-recording.m4a",
            duration: 30.0
        )
        modelContext.insert(entry)                         // 3
        // SwiftData auto-saves periodically, or on app background
    }
}
```

1. `@Environment(\.modelContext)` -- grabs the database context from the environment. The model context is your handle to the database -- you use it to insert, delete, and save.
2. Create a new `JournalEntry` object (just a normal Swift init call)
3. `modelContext.insert(entry)` -- tells SwiftData: "add this to the database." SwiftData will write it to disk automatically.

### Read -- Fetching Entries

```swift
struct JournalListView: View {
    @Query(sort: \JournalEntry.createdAt, order: .reverse)  // 1
    private var entries: [JournalEntry]                       // 2

    var body: some View {
        List(entries) { entry in                              // 3
            Text(entry.transcription)
        }
    }
}
```

1. `@Query` -- a property wrapper that fetches data from SwiftData. The `sort` parameter orders results by `createdAt` in reverse (newest first). This is **live** -- when new entries are inserted, the query automatically re-fetches and the view updates.

2. `entries` is a plain `[JournalEntry]` array, but it's populated and kept in sync by `@Query`.

3. `List(entries)` -- SwiftUI displays each entry in a scrollable list. Because `JournalEntry` has an `id` property, SwiftUI can efficiently diff and animate changes.

### Update -- Editing an Entry

```swift
func updateTranscription(entry: JournalEntry, text: String) {
    entry.transcription = text        // just set the property
    entry.isTranscribed = true        // just set the property
    // SwiftData detects the change and auto-saves
}
```

Because `@Model` classes are observed by SwiftData, you just change properties directly. SwiftData notices the change and persists it. No explicit "save" call needed.

### Delete -- Removing an Entry

```swift
func deleteEntry(_ entry: JournalEntry) {
    // Delete the audio file from disk first
    let audioURL = getDocumentsDirectory()
        .appendingPathComponent("audio")
        .appendingPathComponent(entry.audioFileName)
    try? FileManager.default.removeItem(at: audioURL)

    // Then delete from the database
    modelContext.delete(entry)
}
```

When deleting, we need to clean up both the database record AND the audio file on disk (SwiftData only manages its own database, not random files).

---

## How Audio Files and SwiftData Work Together

SwiftData stores structured data (text, numbers, dates) in SQLite. But audio files are large binary blobs -- storing them in the database would be slow and bloat the DB. So we use a hybrid approach:

```
SwiftData (SQLite database)              File System (Documents/audio/)
┌─────────────────────────────────┐     ┌──────────────────────────────────┐
│ id: 550e8400-...                │     │                                  │
│ createdAt: 2026-06-11 22:30:00  │     │ 550e8400-....m4a  (audio file)   │
│ transcription: "Today I had..." │     │                                  │
│ audioFileName: "550e8400-...m4a"│──── │ (linked by filename)             │
│ duration: 30.0                  │     │                                  │
│ isTranscribed: true             │     │                                  │
└─────────────────────────────────┘     └──────────────────────────────────┘
```

The database stores the **filename** as a string. When we need to play the audio, we reconstruct the full path:

```swift
let audioURL = getDocumentsDirectory()
    .appendingPathComponent("audio")
    .appendingPathComponent(entry.audioFileName)
// Result: /var/mobile/.../Documents/audio/550e8400-....m4a
```

---

## Querying and Filtering

SwiftData supports predicates (filters) using Swift's `#Predicate` macro:

```swift
// Fetch only entries from today
let today = Calendar.current.startOfDay(for: Date())
let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!

@Query(
    filter: #Predicate<JournalEntry> { entry in
        entry.createdAt >= today && entry.createdAt < tomorrow
    },
    sort: \JournalEntry.createdAt,
    order: .reverse
)
private var todayEntries: [JournalEntry]
```

Predicates are type-safe (compiler checks them) and get translated to SQL `WHERE` clauses under the hood.

---

## Key Takeaways

1. `@Model` on a class makes it a database entity -- SwiftData persists all its properties
2. `.modelContainer(for:)` in the app entry point creates the database
3. `@Environment(\.modelContext)` gives you access to insert/delete operations
4. `@Query` fetches data and keeps it live -- views auto-update when data changes
5. To update a model, just set its properties directly -- SwiftData auto-saves
6. Audio files are stored on disk separately; the database just holds the filename
7. SwiftData is ultimately SQLite under the hood -- lightweight, fast, no server needed
