# 12 - Build Log (What We Built and Why)

## What Was Created

### Files Created (16 files total)

```
PhoneJournal/
├── App/
│   ├── PhoneJournalApp.swift        -- 18 lines
│   └── ContentView.swift            -- 35 lines
├── Models/
│   └── JournalEntry.swift           -- 46 lines
├── Views/
│   ├── RecordingView.swift          -- ~370 lines (largest file -- the core UX)
│   ├── JournalListView.swift        -- ~195 lines
│   └── JournalEntryView.swift       -- ~200 lines
├── Services/
│   ├── AudioRecorder.swift          -- ~120 lines
│   ├── AudioPlayer.swift            -- ~90 lines
│   ├── TranscriptionService.swift   -- ~80 lines
│   └── TextProcessor.swift          -- ~90 lines
├── Intents/
│   ├── RecordJournalIntent.swift    -- 24 lines
│   └── PhoneJournalShortcuts.swift  -- 22 lines
├── Utilities/
│   ├── DateFormatting.swift         -- 55 lines
│   ├── StreakCalculator.swift       -- 55 lines
│   └── WidgetHelper.swift           -- 25 lines
├── Assets.xcassets/                 -- asset catalog JSON files
└── Info.plist                       -- permissions config

PhoneJournalWidget/
└── PhoneJournalWidget.swift         -- ~175 lines

README.md                            -- setup instructions
```

---

## Step-by-Step What Was Built

### Step 1: Project Structure + App Entry Point

**PhoneJournalApp.swift** -- The @main entry point. Sets up SwiftData's model container
(the database) and renders ContentView as the root.

**ContentView.swift** -- The root view. Contains:
- A NavigationStack wrapping JournalListView
- A .fullScreenCover for RecordingView (triggered by state)
- .onReceive listener for the .startRecording notification (from Siri intent)
- .onOpenURL handler for deep links (from widget taps)

Both Siri and the widget converge to the same mechanism: set `showRecording = true`.

### Step 2: Data Model

**JournalEntry.swift** -- The SwiftData @Model with fields:
- `id` (UUID), `createdAt` (Date) -- auto-generated, never user-entered
- `rawTranscription` -- untouched Apple Speech output
- `cleanedTranscription` -- after filler removal and cleanup
- `audioFileName` -- reference to the .m4a file on disk
- `duration` -- recording length in seconds
- `isTranscribed` -- flag for "Transcribing..." UI state
- `mood` -- optional emoji from the mood picker

### Step 3: Audio Recorder

**AudioRecorder.swift** -- Wraps AVAudioRecorder with:
- Audio session configuration (playAndRecord category)
- Microphone permission handling
- Start/stop/cancel recording
- Audio level metering for waveform (normalized 0.0-1.0)
- Timer-based polling at 20Hz for smooth UI updates
- File management helpers (audio directory, file URL generation)

### Step 4: Audio Player

**AudioPlayer.swift** -- Wraps AVAudioPlayer with:
- Play/pause/resume/stop controls
- Seek (for the progress scrubber slider)
- AVAudioPlayerDelegate for handling playback completion
- Timer-based currentTime tracking

### Step 5: Transcription + Text Processing

**TranscriptionService.swift** -- Wraps SFSpeechRecognizer with:
- Speech recognition permission handling
- On-device recognition when supported (`requiresOnDeviceRecognition`)
- Async/await API for clean calling code
- Custom error types with user-friendly messages

**TextProcessor.swift** -- Rule-based text cleanup:
- 15+ filler word/phrase regex patterns
- Smart "like" detection (filler vs verb)
- Stutter/repetition removal
- Whitespace cleanup
- Trailing punctuation enforcement

### Step 6: Recording View (the heart of the app)

**RecordingView.swift** -- Full-screen recording experience:
- Auto-starts recording on appear (for Siri/widget entry)
- Large pulsing mic button with animated ring
- Live 50-bar waveform driven by audio levels
- Elapsed time counter (monospacedDigit for clean display)
- Cancel button (discards recording)
- Mood picker after stopping (8 emoji options in a grid)
- Skip option (mood is optional)
- Background transcription after save (entry appears immediately in feed)
- Widget data update on save
- Error handling for permission denial

### Step 7: Journal Feed

**JournalListView.swift** -- Scrollable journal with:
- @Query fetching all entries sorted newest-first
- Grouped by day using DateFormatting.groupByDay
- Sticky section headers ("Today", "Yesterday", "Monday", etc.)
- Entry cards showing: mood emoji, time, transcription preview, duration badge
- Streak banner at top (🔥 X day streak)
- Empty state with Siri hint
- Floating mic button to start new recording
- NavigationLink to entry detail view

### Step 8: Entry Detail

**JournalEntryView.swift** -- Single entry view with:
- Header: mood emoji, relative date, time, duration
- Audio player with Slider scrubber and play/pause button
- Transcription display (read-only by default)
- Edit mode with TextEditor
- Toggle between raw/cleaned transcription
- Delete with confirmation alert
- All via toolbar menu (ellipsis button)

### Step 9: Routing (built into ContentView)

ContentView handles all three entry points converging to RecordingView:
- .onReceive(.startRecording) -- from Siri intent
- .onOpenURL("phonejournal://record") -- from widget deep link
- showRecording state from the in-app mic button

### Step 10: Siri Shortcut

**RecordJournalIntent.swift** -- AppIntent that:
- Opens the app when run
- Posts .startRecording notification
- Returns success to Siri

**PhoneJournalShortcuts.swift** -- Pre-registers 5 Siri phrases
so they work immediately after install.

### Step 11: Widget

**PhoneJournalWidget.swift** -- WidgetKit with:
- TimelineProvider reading from shared App Group UserDefaults
- Small widget (mic icon + streak)
- Medium widget (mic + last entry preview)
- Lock screen widget (circular mic icon)
- Deep link URL (phonejournal://record)

**WidgetHelper.swift** -- Bridge between main app and widget:
- Writes preview data to shared UserDefaults
- Triggers widget timeline refresh

### Step 12: Supporting Files

**DateFormatting.swift** -- Relative day strings, time formatting, duration formatting,
entry grouping by day.

**StreakCalculator.swift** -- Current streak and longest streak calculation.

**Info.plist** -- Microphone + Speech permission strings, URL scheme.

**Asset catalog** -- Accent color (indigo-ish blue with dark mode variant), app icon placeholder.

---

## Architecture Decisions Made

1. **RecordingView auto-starts on appear** -- for Siri/widget entry, the user shouldn't
   have to tap anything after the screen opens.

2. **Transcription is async after save** -- the entry appears in the feed immediately
   with "Transcribing..." placeholder. The user doesn't wait for transcription.

3. **Both raw and cleaned transcription stored** -- user can always see the original.
   Edits go to cleanedTranscription only.

4. **Mood is optional** -- "Skip" button respects that not every entry needs a mood tag.

5. **Widget data via UserDefaults, not SwiftData** -- widgets can't access the main app's
   SwiftData store. App Group UserDefaults is the bridge.

6. **Single notification pattern** -- Siri, widget, and deep links all converge through
   the same .startRecording notification → showRecording state → RecordingView.

---

## What's Next

To get this running in Xcode, follow the README.md setup instructions.
Key things you'll need to do in Xcode that we couldn't do from code:

1. Create the actual .xcodeproj file (File > New > Project)
2. Add files to the project navigator
3. Set up code signing (your Apple ID)
4. Add App Groups capability
5. Create the Widget Extension target
6. Build and run on a real iPhone for audio testing
