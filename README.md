# ThoughtDrop - Voice Journal for iOS

A voice-first journaling app. Record your thoughts with zero friction -- via Siri, a widget, or the app. Audio is transcribed to text automatically. Everything stays on your device.

## Setup Instructions

Since this project needs a proper Xcode project file (.xcodeproj) to build, follow these steps:

### Step 1: Create the Xcode Project

1. Open **Xcode** on your Mac
2. File > New > Project
3. Choose **iOS > App**
4. Configure:
   - Product Name: `PhoneJournal`
   - Organization Identifier: `com.thoughtdrop` (or your own)
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Storage: **SwiftData**
   - Uncheck "Include Tests" for now
5. Save it inside this `phone-journal-app` folder
6. Xcode creates a default project with placeholder files

### Step 2: Replace the Default Files

1. In Xcode's project navigator, **delete** the auto-generated files:
   - `ContentView.swift`
   - `PhoneJournalApp.swift`
   - `Item.swift` (if it exists -- SwiftData template creates this)
2. Drag the following folders from Finder into Xcode's project navigator:
   - `PhoneJournal/App/`
   - `PhoneJournal/Models/`
   - `PhoneJournal/Views/`
   - `PhoneJournal/Services/`
   - `PhoneJournal/Intents/`
   - `PhoneJournal/Utilities/`
3. When prompted, check **"Copy items if needed"** and **"Create folder references"**

### Step 3: Configure the Project

1. Select the project in the navigator > select the **PhoneJournal** target
2. **General** tab:
   - Minimum Deployments: iOS 17.0
   - Device Orientation: Portrait only
3. **Signing & Capabilities** tab:
   - Sign in with your Apple ID
   - Enable "Automatically manage signing"
   - Add capability: **App Groups** > add `group.com.thoughtdrop.phonejournal`
4. **Info** tab:
   - Add the keys from `PhoneJournal/Info.plist`:
     - `NSMicrophoneUsageDescription`
     - `NSSpeechRecognitionUsageDescription`
     - `CFBundleURLTypes` (for the `phonejournal://` deep link)

### Step 4: Add the Widget Extension (Optional for MVP)

1. File > New > Target
2. Choose **Widget Extension**
3. Product Name: `PhoneJournalWidget`
4. Uncheck "Include Configuration App Intent"
5. Replace the generated code with `PhoneJournalWidget/PhoneJournalWidget.swift`
6. Add **App Groups** capability to the widget target too (same group ID)

### Step 5: Build and Run

1. Select an iPhone simulator or connect your real device
2. Press **Cmd+R** to build and run
3. For audio/speech testing, you MUST use a real iPhone (simulator has no mic)

## Project Structure

```
PhoneJournal/
├── App/
│   ├── PhoneJournalApp.swift       -- App entry point
│   └── ContentView.swift           -- Root view + routing
├── Models/
│   └── JournalEntry.swift          -- SwiftData model
├── Views/
│   ├── RecordingView.swift         -- Recording screen (mic, waveform, mood picker)
│   ├── JournalListView.swift       -- Journal feed (grouped by day)
│   └── JournalEntryView.swift      -- Entry detail (playback, edit, delete)
├── Services/
│   ├── AudioRecorder.swift         -- Microphone recording
│   ├── AudioPlayer.swift           -- Audio playback
│   ├── TranscriptionService.swift  -- Apple Speech transcription
│   └── TextProcessor.swift         -- Filler word removal + text cleanup
├── Intents/
│   ├── RecordJournalIntent.swift   -- Siri shortcut
│   └── PhoneJournalShortcuts.swift -- Pre-registered Siri phrases
├── Utilities/
│   ├── DateFormatting.swift        -- Date/time display helpers
│   └── StreakCalculator.swift      -- Journaling streak logic
├── Assets.xcassets/                -- App icon, accent color
└── Info.plist                      -- Permissions

PhoneJournalWidget/
└── PhoneJournalWidget.swift        -- Home screen widget

notes/                              -- Learning documentation
├── 00-how-the-app-works.md
├── 01-swift-and-swiftui-basics.md
├── ...
└── 11-qa-deep-dive.md
```

## Features (MVP)

- Voice recording with auto-timestamp
- On-device speech-to-text transcription
- Filler word removal (um, uh, like, you know)
- Journal feed grouped by date
- Audio playback with scrubber
- Editable transcriptions
- Mood picker (emoji)
- Streak tracking
- Siri shortcut ("Hey Siri, journal a thought")
- Home screen widget (tap to record)
- 100% offline, 100% private
