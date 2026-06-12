# 02 - Xcode Project Structure

## What is Xcode?

Xcode is Apple's IDE (Integrated Development Environment). It's the app where you write Swift code, design UIs, build your app, and test it on a simulator or real device. You **must** use Xcode to build iOS apps -- there's no alternative for native Swift development.

You download it free from the Mac App Store. It only runs on macOS.

---

## What is an Xcode Project?

When you create a new project in Xcode, it generates a folder with a specific structure. Here's what our project will look like and what every piece means:

```
phone-journal-app/
│
├── PhoneJournal.xcodeproj/          -- THE PROJECT FILE (don't edit manually)
│   ├── project.pbxproj              -- build settings, file references, targets
│   └── xcshareddata/                -- shared schemes (how to build/run/test)
│
├── PhoneJournal/                    -- MAIN APP SOURCE CODE
│   ├── App/
│   │   ├── PhoneJournalApp.swift    -- app entry point (like main() or index.js)
│   │   └── ContentView.swift        -- root view (first screen the user sees)
│   │
│   ├── Models/
│   │   └── JournalEntry.swift       -- data model (what a journal entry looks like)
│   │
│   ├── Views/
│   │   ├── JournalListView.swift    -- the scrollable feed of all entries
│   │   ├── JournalEntryView.swift   -- detail view for one entry
│   │   └── RecordingView.swift      -- the recording screen
│   │
│   ├── Services/
│   │   ├── AudioRecorder.swift      -- microphone recording logic
│   │   ├── AudioPlayer.swift        -- audio playback logic
│   │   └── TranscriptionService.swift -- speech-to-text logic
│   │
│   ├── Assets.xcassets/             -- images, app icon, colors
│   │   ├── AppIcon.appiconset/      -- app icon in various sizes
│   │   └── AccentColor.colorset/    -- app's accent/brand color
│   │
│   ├── Info.plist                   -- app configuration (permissions, display name, etc.)
│   └── Preview Content/            -- assets only used in Xcode previews
│
├── PhoneJournalWidget/              -- WIDGET EXTENSION (separate target)
│   ├── PhoneJournalWidget.swift     -- widget definition and timeline
│   └── Info.plist                   -- widget configuration
│
└── PhoneJournalTests/               -- UNIT TESTS (we'll skip for now)
    └── PhoneJournalTests.swift
```

---

## The Important Files Explained

### `PhoneJournal.xcodeproj`

This is **not a file** -- it's a package (a folder that macOS treats as a single item). Double-clicking it opens the project in Xcode. Inside is `project.pbxproj`, which is a massive auto-generated file that tracks:

- Every file in the project
- Build settings (what iOS version to target, what device types to support)
- Targets (main app, widget extension, tests)
- Dependencies (frameworks and libraries)

**Rule: never edit this file by hand.** Xcode manages it. If you need to change build settings, do it through Xcode's UI.

### `PhoneJournalApp.swift` -- The Entry Point

```swift
import SwiftUI
import SwiftData

@main                          // tells iOS: "this is where the app starts"
struct PhoneJournalApp: App {
    var body: some Scene {
        WindowGroup {          // a window group = one window on iPhone
            ContentView()      // the first view that appears
        }
        .modelContainer(for: JournalEntry.self)  // sets up the database
    }
}
```

- `@main` -- this attribute marks the app's entry point. There can only be one `@main` in the entire app
- `App` protocol -- defines the app's structure (what scenes/windows it has)
- `WindowGroup` -- creates the main window. On iPhone, this is the full screen
- `.modelContainer(for:)` -- initializes SwiftData's database and makes it available to all views

This is the equivalent of `ReactDOM.render(<App />)` in React or `createApp().mount()` in Vue.

### `ContentView.swift` -- The Root View

This is the first screen users see. For our app, it'll be a tab view or the journal feed.

### `Info.plist` -- App Configuration

This XML file tells iOS about your app. Critical entries for us:

```xml
<!-- Microphone permission -->
<key>NSMicrophoneUsageDescription</key>
<string>ThoughtDrop needs microphone access to record your journal entries.</string>

<!-- Speech recognition permission -->
<key>NSSpeechRecognitionUsageDescription</key>
<string>ThoughtDrop needs speech recognition to transcribe your recordings.</string>
```

When your app tries to access the microphone or speech recognition for the first time, iOS shows a permission dialog with these exact strings. If you don't include them, the app crashes.

### `Assets.xcassets` -- Asset Catalog

This is where images, app icons, and color definitions live. It's a special Xcode format that handles:

- Multiple image resolutions (@1x, @2x, @3x for different screen densities)
- Dark mode variants (different colors for light/dark mode)
- App icon sizes (iOS requires icons in like 15 different sizes -- the asset catalog handles this)

---

## Targets

A **target** is something Xcode builds. Our project has multiple targets:

| Target | What it builds | Why we need it |
|--------|---------------|----------------|
| PhoneJournal | The main iOS app | This is the app itself |
| PhoneJournalWidget | The home screen widget | Widgets are separate binaries that iOS runs independently |
| PhoneJournalTests | Unit tests | To verify code works correctly |

Each target can have its own source files, Info.plist, and build settings. The widget is a separate target because iOS runs widgets in their own process -- they're not part of the main app.

---

## How Building Works

When you press Cmd+R (Run) in Xcode:

```
1. COMPILE
   Swift source files (.swift) → Swift compiler → machine code

2. LINK
   Machine code + frameworks (SwiftUI, AVFoundation, etc.) → linked binary

3. PACKAGE
   Binary + assets + Info.plist + signing → .app bundle

4. DEPLOY
   .app bundle → iPhone simulator (or real device via USB/WiFi)

5. LAUNCH
   iOS loads the .app → finds @main → creates the App struct → shows first View
```

### Simulator vs Real Device

- **Simulator**: a virtual iPhone running on your Mac. Great for UI development. Does NOT have a real microphone or speech recognition. We'll need workarounds for testing audio.
- **Real device**: your actual iPhone. Requires a free Apple Developer account (or $99/year paid account for App Store distribution). Fully functional -- microphone, Siri, widgets all work.

For audio/speech testing, you'll need to test on a real device.

---

## App Signing and Provisioning (Why iOS Development is Annoying)

Unlike web development where you just deploy to a server, iOS requires **code signing**:

1. You need an Apple Developer account (free for testing on your own device, $99/year for App Store)
2. Xcode generates a **signing certificate** (proves you are you)
3. Xcode creates a **provisioning profile** (ties your certificate to specific apps and devices)
4. Every build is signed with your certificate before it can run on a device

For development, Xcode handles all of this automatically with "Automatically manage signing" checked. Just sign in with your Apple ID.

---

## Key Takeaways

1. `@main` in `PhoneJournalApp.swift` is where the app starts
2. `Info.plist` holds permissions (microphone, speech recognition) -- forget these and you crash
3. The widget is a separate target/binary, not part of the main app code
4. Asset catalogs handle icons, images, and colors across device sizes and dark mode
5. You need a real device to test audio recording and speech recognition
6. Code signing is handled automatically during development -- just sign into Xcode with your Apple ID
