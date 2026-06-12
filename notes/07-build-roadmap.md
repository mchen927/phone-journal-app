# 07 - Build Roadmap (Step-by-Step)

This is the exact order we'll build the app, and why each step comes in this order.

---

## Why This Order?

We build **inside-out**: data model first, then services (recording, playback, transcription), then UI, then entry points (Siri, widget). Each step builds on the previous one:

```
Step 1: Project setup              (the foundation)
Step 2: Data model                 (what we're storing)
Step 3: Audio recorder service     (capturing voice)
Step 4: Audio player service       (playing it back)
Step 5: Transcription service      (converting voice to text)
Step 6: Recording screen           (the core UX)
Step 7: Journal feed               (browsing entries)
Step 8: Entry detail view          (viewing/editing one entry)
Step 9: App entry point + routing  (wiring it all together)
Step 10: Siri shortcut             (voice activation)
Step 11: Widget                    (one-tap activation)
Step 12: Polish                    (animations, error states, edge cases)
```

---

## Step 1: Xcode Project Setup

**What we do:** Create a new Xcode project with SwiftUI + SwiftData.

**What we configure:**
- Target iOS 17+ (for SwiftData, modern App Intents, and improved on-device speech)
- Add `Info.plist` entries for microphone and speech recognition permissions
- Set up the project folder structure (Models/, Views/, Services/, etc.)
- Create the audio storage directory

**What you learn:**
- How Xcode projects are structured
- What `Info.plist` is and why permissions matter
- How SwiftUI app lifecycle works (`@main`, `WindowGroup`, `.modelContainer`)

**Files created:**
- `PhoneJournalApp.swift` -- app entry point
- `ContentView.swift` -- root view (placeholder for now)
- `Info.plist` modifications -- permissions

---

## Step 2: Data Model

**What we do:** Define the `JournalEntry` SwiftData model.

**Why this is first:** Everything else revolves around this model. The recorder creates entries. The feed displays entries. The detail view edits entries. Without defining what an "entry" is, we can't build anything else.

**What you learn:**
- `@Model` macro and how SwiftData persistence works
- UUID, Date, TimeInterval types
- Initializers in Swift
- How SwiftData auto-generates database schema from Swift properties

**Files created:**
- `Models/JournalEntry.swift`

---

## Step 3: Audio Recorder Service

**What we do:** Build the `AudioRecorder` class that wraps `AVAudioRecorder`.

**Why now:** Before we can build the recording UI, we need the actual recording engine. The service is independent of any UI -- it's pure logic.

**What you learn:**
- `AVAudioSession` configuration
- `AVAudioRecorder` setup with format settings (AAC, sample rate, channels)
- `@Observable` for reactive state
- File system operations (creating directories, generating file URLs)
- Timer-based polling for elapsed time
- Audio metering for waveform visualization

**Files created:**
- `Services/AudioRecorder.swift`

---

## Step 4: Audio Player Service

**What we do:** Build the `AudioPlayer` class that wraps `AVAudioPlayer`.

**Why now:** The entry detail view needs playback. Building the player alongside the recorder lets us test the full record → play cycle.

**What you learn:**
- `AVAudioPlayer` setup and lifecycle
- Delegate pattern (`AVAudioPlayerDelegate`)
- Seeking/scrubbing audio
- Handling playback completion

**Files created:**
- `Services/AudioPlayer.swift`

---

## Step 5: Transcription Service

**What we do:** Build the `TranscriptionService` using Apple's Speech framework.

**Why now:** This is the last service layer. After this, we have all three engines (record, play, transcribe) and can build the UI that uses them.

**What you learn:**
- `SFSpeechRecognizer` and `SFSpeechURLRecognitionRequest`
- On-device vs server-based speech recognition
- Permission handling (speech recognition authorization)
- async/await in Swift
- Error handling with custom error types

**Files created:**
- `Services/TranscriptionService.swift`

---

## Step 6: Recording Screen (The Core UX)

**What we do:** Build `RecordingView` -- the screen users see when they record a journal entry.

**Why now:** This is the heart of the app. We have all three services ready. Now we build the UI that ties them together.

**UI elements:**
- Large pulsing microphone button (tap to start/stop)
- Live audio waveform visualization
- Elapsed time counter
- Cancel and save buttons
- Auto-starts recording on appear (for Siri/widget entry)

**What you learn:**
- SwiftUI view composition (combining VStack, HStack, ZStack)
- `@State` and `@Environment` property wrappers
- SwiftUI animations (pulsing mic, waveform bars)
- `onAppear` / `onDisappear` lifecycle
- Presenting views with `.fullScreenCover`
- Integrating `@Observable` services with SwiftUI views

**Files created:**
- `Views/RecordingView.swift`

---

## Step 7: Journal Feed

**What we do:** Build `JournalListView` -- the scrollable feed of all journal entries.

**Why now:** With recording working, we need a place to see saved entries.

**UI elements:**
- Entries grouped by date (Today, Yesterday, June 10, etc.)
- Each entry card shows: time, transcription preview, duration
- Pull-to-refresh (future)
- Floating "+" button to start new recording
- Swipe-to-delete

**What you learn:**
- `@Query` for fetching SwiftData models
- `List` and `ForEach` in SwiftUI
- Date formatting and grouping
- `NavigationStack` and `NavigationLink`
- Swipe actions (`.onDelete`)

**Files created:**
- `Views/JournalListView.swift`
- `Utilities/DateFormatting.swift`

---

## Step 8: Entry Detail View

**What we do:** Build `JournalEntryView` -- the detail view for a single entry.

**Why now:** Users need to view full transcriptions, play back audio, and edit text.

**UI elements:**
- Full transcription text (editable with `TextEditor`)
- Audio playback controls (play/pause button, progress scrubber)
- Entry timestamp
- Delete button
- "Transcribing..." state (for entries still being processed)

**What you learn:**
- `TextEditor` for multi-line editable text
- `Slider` for audio scrubbing
- Binding SwiftData model properties to UI
- Time formatting (seconds → "1:30")
- Conditional UI based on `isTranscribed` state

**Files created:**
- `Views/JournalEntryView.swift`

---

## Step 9: App Entry Point + Routing

**What we do:** Wire everything together in `PhoneJournalApp.swift` and `ContentView.swift`.

**Why now:** All individual pieces work. Now we connect them with navigation, deep link handling, and notification listening.

**What you learn:**
- `NavigationStack` routing
- `.onOpenURL` for deep links
- `NotificationCenter` publisher/subscriber pattern
- `.fullScreenCover` for modal presentation
- App-level state management

**Files modified:**
- `App/PhoneJournalApp.swift`
- `App/ContentView.swift`

---

## Step 10: Siri Shortcut

**What we do:** Add `RecordJournalIntent` using App Intents framework.

**Why now:** Core app works. Now we add the first frictionless entry point.

**What you learn:**
- `AppIntent` protocol
- `AppShortcutsProvider` for auto-registered phrases
- How Siri discovers and triggers intents
- `@MainActor` and thread safety
- Testing Siri shortcuts in the simulator and on device

**Files created:**
- `Intents/RecordJournalIntent.swift`
- `Intents/PhoneJournalShortcuts.swift`

---

## Step 11: Widget

**What we do:** Add a WidgetKit home screen widget.

**Why now:** Second frictionless entry point. Requires the most setup (separate target, App Group, deep linking).

**What you learn:**
- WidgetKit architecture (TimelineProvider, TimelineEntry, Widget)
- Creating a new target in Xcode (widget extension)
- App Groups for shared data between app and widget
- Deep link URLs (`.widgetURL`, `.onOpenURL`)
- `WidgetCenter.shared.reloadAllTimelines()` for manual refresh

**Files created:**
- `PhoneJournalWidget/PhoneJournalWidget.swift`

**Xcode configuration:**
- New widget extension target
- App Group capability on both targets

---

## Step 12: Polish

**What we do:** Refine the UX with animations, error handling, and edge cases.

**Things to polish:**
- Smooth recording waveform animation
- Haptic feedback on record start/stop
- Error states (permission denied, transcription failed)
- Empty state (no entries yet -- show onboarding prompt)
- App icon design
- Dark mode support (SwiftUI handles most of this automatically)
- Accessibility (VoiceOver labels, Dynamic Type)

---

## Testing Strategy

| What | How | Where |
|------|-----|-------|
| UI layout | Xcode previews + Simulator | Mac |
| Navigation flow | Simulator | Mac |
| Audio recording | **Real device only** | iPhone |
| Speech transcription | **Real device only** | iPhone |
| Siri shortcut | **Real device only** | iPhone |
| Widget | Simulator (basic) or real device (full) | Both |

The simulator doesn't have a real microphone or speech recognition engine. For anything audio-related, you must test on a physical iPhone.

---

## Estimated Build Time

| Step | Estimated Time | Complexity |
|------|---------------|------------|
| 1. Project setup | 15 min | Low |
| 2. Data model | 10 min | Low |
| 3. Audio recorder | 30 min | Medium |
| 4. Audio player | 20 min | Medium |
| 5. Transcription service | 20 min | Medium |
| 6. Recording screen | 45 min | High |
| 7. Journal feed | 30 min | Medium |
| 8. Entry detail | 30 min | Medium |
| 9. App routing | 20 min | Medium |
| 10. Siri shortcut | 20 min | Low |
| 11. Widget | 30 min | Medium |
| 12. Polish | 60 min | Variable |
| **Total** | **~5-6 hours** | |

These estimates are for the code generation. Understanding what each piece does (reading these notes, experimenting) will take additional time -- and that's time well spent.

---

## What We're NOT Building (Yet)

To keep scope tight for the MVP:

- No user accounts or authentication
- No cloud sync (that's paid tier, Phase 3)
- No Whisper API integration (stubbed for later)
- No search functionality
- No export feature
- No onboarding flow
- No settings screen
- No analytics or crash reporting

We'll add these in future iterations. The goal of the MVP is: record, transcribe, save, browse, and play back -- with Siri and widget entry points.
