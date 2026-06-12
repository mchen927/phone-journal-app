# 06 - Siri Shortcuts and Home Screen Widgets

These are the two zero-friction entry points that make this app special. Without them, our app is just another voice recorder. With them, the user never opens the app manually.

---

## Part 1: Siri Shortcuts (App Intents)

### What Are Siri Shortcuts?

Siri Shortcuts let users trigger actions in your app with their voice. The user says "Hey Siri, journal a thought" and your app opens directly to the recording screen.

There are two frameworks for this:

| Framework | Era | Status |
|-----------|-----|--------|
| SiriKit / INIntent | iOS 10-15 | Legacy, complex, limited |
| **App Intents** | iOS 16+ | Modern, simple, what we use |

**App Intents** (introduced iOS 16) is the new system. It's simpler, uses pure Swift (no XML config files), and integrates with Siri, Shortcuts app, Spotlight, and more.

### How It Works

```
User says: "Hey Siri, journal a thought"
    ↓
Siri hears "Hey Siri" → wakes up
    ↓
Siri hears "journal a thought" → searches registered App Intents
    ↓
Matches our RecordJournalIntent → triggers it
    ↓
Our intent runs → opens the app → navigates to RecordingView
    ↓
User starts talking immediately
```

### The Code

```swift
import AppIntents

struct RecordJournalIntent: AppIntent {                     // 1

    static var title: LocalizedStringResource =              // 2
        "Record a Journal Entry"

    static var description: IntentDescription =              // 3
        IntentDescription("Start recording a new voice journal entry.")

    static var openAppWhenRun: Bool = true                   // 4

    @MainActor                                               // 5
    func perform() async throws -> some IntentResult {       // 6
        NotificationCenter.default.post(                     // 7
            name: .startRecording,
            object: nil
        )
        return .result()                                     // 8
    }
}
```

**Line by line:**

1. `struct RecordJournalIntent: AppIntent` -- defines a new App Intent. It's a struct that conforms to the `AppIntent` protocol. iOS discovers these automatically at compile time -- no registration needed.

2. `static var title` -- the human-readable name of the intent. Shows up in the Shortcuts app and Siri suggestions. `LocalizedStringResource` supports automatic localization.

3. `static var description` -- explains what the intent does. Shown in the Shortcuts app under the intent title.

4. `static var openAppWhenRun: Bool = true` -- tells iOS to launch and foreground the app when this intent runs. Without this, the intent would run in the background (useful for other types of intents, but we need the UI visible for recording).

5. `@MainActor` -- ensures `perform()` runs on the main thread. UI operations (like posting notifications that update views) must happen on the main thread.

6. `func perform() async throws -> some IntentResult` -- the code that runs when the intent is triggered. `async` because it might do async work. `throws` because it might fail. Returns an `IntentResult` to tell Siri what happened.

7. `NotificationCenter.default.post(...)` -- sends an internal notification to the app: "hey, start recording." The app's main view listens for this notification and navigates to the recording screen. `NotificationCenter` is iOS's pub/sub system for in-app messaging (not push notifications -- this is purely internal).

8. `.result()` -- tells Siri the intent succeeded. Siri shows a brief confirmation.

### How the App Listens for the Intent

In the main content view:

```swift
struct ContentView: View {
    @State private var showRecording = false

    var body: some View {
        NavigationStack {
            JournalListView()
                .fullScreenCover(isPresented: $showRecording) {
                    RecordingView()
                }
        }
        .onReceive(NotificationCenter.default.publisher(for: .startRecording)) { _ in
            showRecording = true    // opens the recording screen
        }
    }
}

extension Notification.Name {
    static let startRecording = Notification.Name("startRecording")
}
```

When the intent posts the `.startRecording` notification, `ContentView` receives it and presents the recording screen as a full-screen modal.

### App Shortcuts (Auto-Suggested Phrases)

You can pre-register phrases so Siri knows about them without the user manually setting up a shortcut:

```swift
struct PhoneJournalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RecordJournalIntent(),
            phrases: [
                "Journal a thought with \(.applicationName)",
                "Record a journal entry with \(.applicationName)",
                "New journal entry in \(.applicationName)",
                "Capture a thought with \(.applicationName)"
            ],
            shortTitle: "Journal a Thought",
            systemImageName: "mic.fill"
        )
    }
}
```

These phrases are registered with Siri automatically when the app is installed. The user can say any of these without manual setup. `\(.applicationName)` is replaced with your app's name.

---

## Part 2: Home Screen Widgets (WidgetKit)

### What is WidgetKit?

WidgetKit lets you create small, glanceable views that live on the home screen or lock screen. For our app, the widget is a "tap to record" button -- one tap to start journaling.

**Important architectural detail:** Widgets are NOT part of your app. They run in a separate process managed by iOS. They can't directly access your app's state or run code in your app. They communicate with your app through:

1. **Deep links** (URLs that open your app to a specific screen)
2. **Shared data** via App Groups (a shared file container both the app and widget can access)

### Widget Sizes

| Size | Name | What to show |
|------|------|-------------|
| Small | `systemSmall` | Mic icon + "Tap to record" |
| Medium | `systemMedium` | Mic icon + last entry preview |
| Lock Screen | `accessoryCircular` | Just a mic icon |

### The Code

Widgets have three components: a **Timeline Provider** (decides what data to show and when to refresh), an **Entry** (the data for a single point in time), and a **View** (the UI).

```swift
import WidgetKit
import SwiftUI

// 1. The data for a single widget render
struct JournalWidgetEntry: TimelineEntry {              // 1
    let date: Date                                      // 2
    let lastEntryPreview: String?                       // 3
    let lastEntryTime: Date?
}

// 2. Provides data to the widget
struct JournalWidgetProvider: TimelineProvider {         // 4

    // Placeholder while widget loads
    func placeholder(in context: Context) -> JournalWidgetEntry {
        JournalWidgetEntry(date: Date(), lastEntryPreview: "Tap to record...", lastEntryTime: nil)
    }

    // Quick snapshot for widget gallery
    func getSnapshot(in context: Context, completion: @escaping (JournalWidgetEntry) -> Void) {
        let entry = JournalWidgetEntry(date: Date(), lastEntryPreview: "Today was a good day...", lastEntryTime: Date())
        completion(entry)
    }

    // The actual timeline of data
    func getTimeline(in context: Context, completion: @escaping (Timeline<JournalWidgetEntry>) -> Void) {  // 5
        let entry = JournalWidgetEntry(
            date: Date(),
            lastEntryPreview: loadLastEntryPreview(),   // 6
            lastEntryTime: loadLastEntryTime()
        )
        let timeline = Timeline(entries: [entry], policy: .never)  // 7
        completion(timeline)
    }

    private func loadLastEntryPreview() -> String? {
        // Read from shared UserDefaults (App Group)
        let defaults = UserDefaults(suiteName: "group.com.yourname.phonejournal")
        return defaults?.string(forKey: "lastEntryPreview")
    }

    private func loadLastEntryTime() -> Date? {
        let defaults = UserDefaults(suiteName: "group.com.yourname.phonejournal")
        return defaults?.object(forKey: "lastEntryTime") as? Date
    }
}

// 3. The widget view
struct JournalWidgetView: View {                        // 8
    var entry: JournalWidgetEntry

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "mic.circle.fill")
                .font(.system(size: 36))
                .foregroundColor(.blue)

            Text("Tap to Record")
                .font(.caption)
                .fontWeight(.medium)

            if let preview = entry.lastEntryPreview {
                Text(preview)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// 4. The widget definition
struct PhoneJournalWidget: Widget {                     // 9
    let kind: String = "PhoneJournalWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: JournalWidgetProvider()
        ) { entry in
            JournalWidgetView(entry: entry)
        }
        .configurationDisplayName("Quick Record")
        .description("Tap to start a voice journal entry.")
        .supportedFamilies([.systemSmall, .accessoryCircular])  // 10
    }
}
```

**Key concepts:**

1. `TimelineEntry` -- a protocol for widget data at a specific point in time. Widgets are timeline-based: iOS asks "what should the widget show now?" and "when should I ask again?"

2. `let date: Date` -- required by `TimelineEntry`. The date/time this entry represents.

3. `lastEntryPreview: String?` -- optional data we add. Shows a preview of the most recent journal entry.

4. `TimelineProvider` -- provides widget data. Has three methods:
   - `placeholder` -- shown while the widget loads (uses placeholder data)
   - `getSnapshot` -- shown in the widget gallery when users browse widgets
   - `getTimeline` -- the actual data for display

5. `getTimeline` -- the main method. iOS calls this to get the widget's content.

6. `loadLastEntryPreview()` -- reads the last entry from **shared** UserDefaults (via App Group). Widgets can't access SwiftData directly, so the main app writes a preview to shared storage whenever a new entry is created.

7. `Timeline(entries: [entry], policy: .never)` -- the timeline has one entry and the refresh policy is `.never` (don't auto-refresh). The main app manually triggers a widget refresh when new entries are created using `WidgetCenter.shared.reloadAllTimelines()`.

8. `JournalWidgetView` -- a regular SwiftUI view that renders the widget UI.

9. `Widget` protocol -- defines the widget itself. The `kind` string is a unique identifier.

10. `.supportedFamilies` -- which sizes this widget supports. `.systemSmall` is the small home screen widget. `.accessoryCircular` is a circular lock screen widget.

### Deep Linking (How the Widget Opens the App)

When a user taps the widget, we want it to open the recording screen. We use a deep link URL:

```swift
// In the widget view:
struct JournalWidgetView: View {
    var entry: JournalWidgetEntry

    var body: some View {
        VStack { /* ... */ }
            .widgetURL(URL(string: "phonejournal://record"))  // the deep link
    }
}
```

In the main app, we handle this URL:

```swift
@main
struct PhoneJournalApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in                              // 1
                    if url.host == "record" {
                        NotificationCenter.default.post(         // 2
                            name: .startRecording,
                            object: nil
                        )
                    }
                }
        }
    }
}
```

1. `.onOpenURL` -- a SwiftUI modifier that fires when the app is opened via a URL (deep link). Works for widget taps, web links, and other apps opening your app.

2. Posts the same `.startRecording` notification that the Siri intent uses. Same mechanism, different trigger. ContentView listens for this and shows the recording screen.

### App Groups (Shared Data Between App and Widget)

Since widgets run in a separate process, they can't access the main app's SwiftData database directly. We use an **App Group** -- a shared container that both the app and widget can read/write to.

Setup:
1. In Xcode, go to your app target > Signing & Capabilities > + Capability > App Groups
2. Add a group: `group.com.yourname.phonejournal`
3. Do the same for the widget target
4. Both now share a UserDefaults suite with that identifier

In the main app (after saving a new entry):

```swift
func updateWidgetData(entry: JournalEntry) {
    let defaults = UserDefaults(suiteName: "group.com.yourname.phonejournal")
    defaults?.set(entry.transcription, forKey: "lastEntryPreview")
    defaults?.set(entry.createdAt, forKey: "lastEntryTime")

    // Tell the widget to refresh
    WidgetCenter.shared.reloadAllTimelines()
}
```

---

## The Three Entry Points Summary

```
Entry Point 1: SIRI
"Hey Siri, journal a thought"
    → App Intents framework matches phrase
    → RecordJournalIntent.perform() runs
    → Posts .startRecording notification
    → ContentView shows RecordingView

Entry Point 2: WIDGET TAP
User taps widget on home/lock screen
    → Widget's deep link URL fires: phonejournal://record
    → App launches/foregrounds
    → .onOpenURL fires
    → Posts .startRecording notification
    → ContentView shows RecordingView

Entry Point 3: IN-APP
User opens app manually
    → Sees journal feed
    → Taps "+" button
    → showRecording = true
    → ContentView shows RecordingView

All three converge to the same place: RecordingView
```

---

## Key Takeaways

1. **App Intents** is the modern Siri framework -- pure Swift, auto-discovered, no config files
2. The intent posts a notification, and the app's ContentView reacts by showing the recording screen
3. `AppShortcutsProvider` pre-registers phrases so users don't need manual shortcut setup
4. **Widgets** run in a separate process -- they can't directly access your app's code or data
5. Widgets communicate with the app via **deep link URLs** (`phonejournal://record`)
6. Shared data between app and widget uses **App Groups** (shared UserDefaults)
7. The main app calls `WidgetCenter.shared.reloadAllTimelines()` to refresh widget content
8. All three entry points (Siri, widget, in-app button) converge to the same RecordingView
