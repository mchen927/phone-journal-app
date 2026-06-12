# ThoughtDrop - Complete TODO List

> Paste this file into a new Cursor session for full project context.
> This covers everything: MVP fixes, bugs to watch for, and all future features.

---

## PROJECT CONTEXT

ThoughtDrop is a voice-first iOS journaling app built with SwiftUI + SwiftData.
The user records their thoughts via Siri, a home screen widget, or in-app button.
Audio is transcribed to text via Apple Speech (on-device), filler words are removed,
and entries are saved with auto-captured timestamps and optional mood tags.

**Tech stack:** SwiftUI, SwiftData, AVFoundation, Speech framework, App Intents, WidgetKit
**Min iOS:** 17.0
**Current state:** MVP code complete (not yet compiled in Xcode)

---

## PHASE 0: XCODE SETUP (must do first)

- [ ] Create new Xcode project (iOS > App, SwiftUI, SwiftData)
- [ ] Delete Xcode's auto-generated placeholder files (ContentView.swift, Item.swift)
- [ ] Add all source folders to project (App/, Models/, Views/, Services/, Intents/, Utilities/)
- [ ] Add Info.plist entries for NSMicrophoneUsageDescription and NSSpeechRecognitionUsageDescription
- [ ] Add URL scheme: phonejournal:// (in Info.plist CFBundleURLTypes)
- [ ] Add App Groups capability: group.com.thoughtdrop.phonejournal
- [ ] Set minimum deployment target to iOS 17.0
- [ ] Enable "Automatically manage signing" with your Apple ID
- [ ] Build and fix any compilation errors (first-time compile issues are normal)
- [ ] Test on iPhone simulator (UI only -- audio/speech won't work)
- [ ] Test on real iPhone (audio recording, playback, transcription)

### Widget Setup (separate target)
- [ ] File > New > Target > Widget Extension (name: PhoneJournalWidget)
- [ ] Replace generated code with PhoneJournalWidget/PhoneJournalWidget.swift
- [ ] Add App Groups capability to the widget target (same group ID)
- [ ] Fix the widget to render different views per WidgetFamily size (currently always renders SmallWidgetView)

---

## PHASE 1: MVP BUGS & FIXES (fix before anything else)

### Likely Compilation Fixes
- [ ] TranscriptionService.transcribe() -- the async recognitionTask API may need adjustment depending on exact iOS 17 SDK. If `recognizer.recognitionTask(with:)` doesn't have an async overload, wrap the delegate-based API with withCheckedThrowingContinuation
- [ ] RecordingView uses AVURLAsset for duration -- make sure CoreMedia is linked in the target's frameworks
- [ ] JournalEntry needs to conform to Hashable for NavigationLink(value:) -- @Model may handle this automatically, but verify
- [ ] The `@Observable` macro requires iOS 17 -- if targeting iOS 16, replace with ObservableObject + @Published

### Known UX Issues
- [ ] RecordingView auto-starts recording on appear -- if mic permission hasn't been granted yet, this could show the permission dialog THEN immediately start recording. Should show a "tap to start" state first for first-time users
- [ ] The mood picker "Save" button is disabled when no mood is selected, but "Skip" works. Consider making "Save" always enabled (treat no selection as "no mood" same as Skip)
- [ ] JournalEntryView audio playback -- if the audio file doesn't exist (deleted externally), the play button will crash. Add a file existence check
- [ ] Widget currently doesn't correctly switch between small/medium/lock screen layouts. Fix the Widget body to use @Environment(\.widgetFamily) to pick the right view

### Data Integrity
- [ ] When deleting entries, verify the audio file is actually deleted from Documents/audio/
- [ ] Add try/catch around modelContext.insert() and modelContext.delete() for safety
- [ ] Handle the edge case where transcription completes but the entry was already deleted

---

## PHASE 1.5: MVP POLISH (before showing to anyone)

### UI Polish
- [ ] Add haptic feedback (UIImpactFeedbackGenerator) on record start/stop and save
- [ ] Smooth the waveform animation (currently snaps, should ease)
- [ ] Add a subtle pulse animation to the record button when idle
- [ ] Improve empty state: add a small illustration or more engaging copy
- [ ] Add a "Transcription failed -- tap to retry" button in JournalEntryView
- [ ] Show recording duration on the mood picker screen (so user knows how long they recorded)
- [ ] Add pull-to-refresh on the journal feed (even though @Query auto-updates, it feels right)

### Onboarding
- [ ] First-launch onboarding screen (3-4 pages):
  1. "Your voice journal" -- explain the concept
  2. "Set up Siri" -- prompt to try "Hey Siri, journal a thought"  
  3. "Add the widget" -- guide to add home screen widget
  4. "Set up Vocal Shortcuts" (optional) -- walk through Settings > Accessibility
  5. "Action Button" (iPhone 15 Pro+ only) -- guide to assign the shortcut
- [ ] Request microphone + speech recognition permissions during onboarding (before first recording)
- [ ] Store a "hasCompletedOnboarding" flag in UserDefaults

### Audio
- [ ] Handle audio session interruptions (phone call, Siri activation mid-recording)
  - AVAudioSession.interruptionNotification -- pause recording, resume after
- [ ] Handle audio route changes (headphones plugged in/out during recording)
- [ ] Test with AirPods and Bluetooth headphones

---

## PHASE 2: ENGAGEMENT FEATURES

### Streak System (gamification)
- [ ] Add a "longest streak" display alongside current streak
- [ ] Weekly goal: "Journal X days this week" with a progress ring/bar
- [ ] Milestone celebrations: "10 entries!", "30 day streak!", "100 entries!"
  - Show a confetti animation or celebratory modal
- [ ] Add streak data to the widget (already partially done)

### Mood Tracking
- [ ] Track mood data over time
- [ ] Mood trend chart (line graph or emoji timeline on a dashboard screen)
- [ ] "Most common mood this week/month" stat
- [ ] Allow mood editing after the fact (in entry detail view)

### Dashboard / Analytics Screen
- [ ] New screen: "Insights" (tab or button from feed)
- [ ] Entries per day/week/month bar chart
- [ ] Mood over time line chart
- [ ] Average entry duration trend
- [ ] Time-of-day heatmap (when do you journal most?)
- [ ] Total entries and total recording time stats
- [ ] Word cloud of most common words/topics (stretch goal)
- [ ] Use Swift Charts framework for visualizations

### Personal Vocabulary
- [ ] Track when user edits a transcription (diff the before/after)
- [ ] Store frequently corrected words in a PersonalVocabulary @Model
- [ ] Apply corrections automatically to future transcriptions
- [ ] Settings screen to manage vocabulary entries

### Search
- [ ] Full-text search across all transcriptions
- [ ] Search by date range
- [ ] Search by mood
- [ ] Spotlight integration (make entries searchable from iOS home screen)

---

## PHASE 3: AI FEATURES (iOS 26 + Apple Intelligence)

### On-Device AI Journal Polish
- [ ] Check SystemLanguageModel.default.isAvailable at runtime
- [ ] Build JournalPolisher service using FoundationModels framework
- [ ] Prompt: rewrite raw transcription as clean first-person journal prose
- [ ] Store polished text in a new field: polishedTranscription
- [ ] UI toggle: Raw / Cleaned / Polished in entry detail view
- [ ] Graceful fallback to rule-based cleanup when AI is unavailable

### AI Mood Detection
- [ ] Use Foundation Models to detect mood from transcription text
- [ ] Use @Generable struct to get structured output (mood + confidence)
- [ ] Auto-fill mood when user skips the manual picker
- [ ] Compare AI mood vs user-selected mood for accuracy metrics

### AI Topic Tagging
- [ ] Extract 2-4 word topic summary from each entry using Foundation Models
- [ ] Store as topicSummary field on JournalEntry
- [ ] Display topic tags on entry cards in the feed
- [ ] Filter/search by topic

### AI Summaries
- [ ] Weekly summary: "Here's what your week looked like" narrative
- [ ] Monthly summary with mood trends and topic patterns
- [ ] Handle the 4,096 token context window limit:
  - Summarize entries individually first, then summarize the summaries
  - Or use RAG-style approach: select most representative entries

### AI Chat (like HeyDiary)
- [ ] "Chat with your journal" feature
- [ ] Use LanguageModelSession for multi-turn conversation
- [ ] Provide relevant entries as context (via RAG / search)
- [ ] Example queries: "What kind of person am I?", "When was I happiest this month?"

---

## PHASE 4: PREMIUM / MONETIZATION

### iCloud Sync (Paid Tier)
- [ ] Migrate SwiftData container to use CloudKit backing store
- [ ] Handle sync conflicts (last-write-wins or merge strategy)
- [ ] Sync audio files via iCloud Drive (not CloudKit -- files are too large)
- [ ] Test across iPhone, iPad, Mac (if supporting those platforms)
- [ ] Show sync status indicator in the app

### OpenAI Whisper Transcription (Paid Tier)
- [ ] Create WhisperService conforming to a TranscriptionProvider protocol
- [ ] API key management (stored in Keychain, not UserDefaults)
- [ ] Upload audio to Whisper API, receive transcription
- [ ] Settings toggle: "Use enhanced transcription" (Whisper vs Apple Speech)
- [ ] Handle API errors, rate limits, network failures
- [ ] Show which transcription engine was used on each entry

### Subscription Management
- [ ] Implement StoreKit 2 for in-app subscriptions
- [ ] Free tier: all core features + basic text cleanup
- [ ] Premium tier ($3-5/month): Whisper, iCloud sync, AI features, advanced analytics
- [ ] Paywall screen design
- [ ] Restore purchases flow
- [ ] Receipt validation

### Export
- [ ] Export single entry as text (share sheet)
- [ ] Export single entry audio (share sheet)
- [ ] Export all entries as:
  - Plain text file (one entry per block, with dates)
  - JSON (for backup/import)
  - PDF (formatted journal pages)
- [ ] Export audio files as zip

---

## PHASE 5: PLATFORM EXPANSION

### Apple Watch App
- [ ] Create watchOS app target
- [ ] Simple record button complication
- [ ] "Raise to speak" integration
- [ ] Sync entries to iPhone via Watch Connectivity

### iPad Support
- [ ] Adaptive layout for larger screens
- [ ] Split view: feed on left, entry detail on right
- [ ] Keyboard shortcuts for power users

### Mac Support (Catalyst or native)
- [ ] Menu bar quick-record widget
- [ ] Keyboard shortcut to start recording
- [ ] Full journal browsing and playback

---

## PHASE 6: ADVANCED FEATURES

### Custom Wake Word
- [ ] Train a wake word model using Outspoken or Heed (ONNX format)
- [ ] Integrate ONNX Runtime for iOS
- [ ] Implement always-listening mode (charging-only to preserve battery)
- [ ] Settings: choose trigger phrase, enable/disable
- [ ] Handle false positives gracefully

### Live Transcription (Real-Time)
- [ ] Switch from file-based to streaming transcription during recording
- [ ] Use SFSpeechAudioBufferRecognitionRequest instead of URL-based
- [ ] Show live text as user speaks (partial results)
- [ ] Higher complexity but better UX for long recordings

### Photo Attachments
- [ ] Allow attaching photos to journal entries
- [ ] Camera capture or photo library picker
- [ ] Display photos in entry detail view
- [ ] Store photos in Documents alongside audio

### Location Tagging
- [ ] Optionally tag entries with location
- [ ] "At home", "At work", "Coffee shop" etc.
- [ ] Map view showing where entries were created
- [ ] Requires CoreLocation permission

### Journaling Prompts
- [ ] Daily prompt suggestions ("What are you grateful for?", "What challenged you today?")
- [ ] Rotate prompts daily
- [ ] Show prompt before recording starts
- [ ] Allow skipping the prompt

### Shared Journals
- [ ] Share a journal feed with a partner/friend/therapist
- [ ] Privacy controls (share text only, not audio)
- [ ] Requires CloudKit sharing or a backend service

---

## TECHNICAL DEBT & ARCHITECTURE

- [ ] Add unit tests for TextProcessor (filler removal, stutter cleanup)
- [ ] Add unit tests for StreakCalculator
- [ ] Add unit tests for DateFormatting
- [ ] Add UI tests for core flows (record, save, browse, play)
- [ ] Extract a TranscriptionProvider protocol so Apple Speech and Whisper are swappable
- [ ] Add proper error handling throughout (currently some errors are silently caught)
- [ ] Add analytics/crash reporting (TelemetryDeck for privacy-first analytics)
- [ ] Performance profile: ensure @Query doesn't lag with 1000+ entries
- [ ] Add database migration strategy for when we add new fields to JournalEntry
- [ ] Accessibility audit: VoiceOver labels, Dynamic Type support, color contrast

---

## FILE REFERENCE

```
PhoneJournal/
├── App/
│   ├── PhoneJournalApp.swift        -- @main entry, SwiftData container
│   └── ContentView.swift            -- Root view, Siri/widget/deep link routing
├── Models/
│   └── JournalEntry.swift           -- @Model: id, createdAt, transcriptions, audio, mood
├── Views/
│   ├── RecordingView.swift          -- Record screen: mic button, waveform, mood picker
│   ├── JournalListView.swift        -- Feed: grouped by day, streak, entry cards
│   └── JournalEntryView.swift       -- Detail: playback, transcription, edit, delete
├── Services/
│   ├── AudioRecorder.swift          -- AVAudioRecorder wrapper, metering
│   ├── AudioPlayer.swift            -- AVAudioPlayer wrapper, seek
│   ├── TranscriptionService.swift   -- SFSpeechRecognizer, on-device
│   └── TextProcessor.swift          -- Regex filler removal, stutter cleanup
├── Intents/
│   ├── RecordJournalIntent.swift    -- AppIntent for Siri
│   └── PhoneJournalShortcuts.swift  -- Pre-registered Siri phrases
├── Utilities/
│   ├── DateFormatting.swift         -- Relative dates, time strings, duration
│   ├── StreakCalculator.swift       -- Current + longest streak
│   └── WidgetHelper.swift           -- App Group bridge to widget
├── Assets.xcassets/                 -- Accent color, app icon
└── Info.plist                       -- Permissions, URL scheme

PhoneJournalWidget/
└── PhoneJournalWidget.swift         -- WidgetKit: timeline, views, deep link
```

---

## KEY DECISIONS ALREADY MADE

1. **Native SwiftUI** (not React Native) -- best Siri/widget/Speech integration
2. **SwiftData** for persistence (not Core Data, not Realm)
3. **Apple Speech** for free tier transcription (on-device, private)
4. **App Intents** for Siri (not legacy SiriKit)
5. **Audio stored as .m4a files** on disk, referenced by filename in SwiftData
6. **Filler removal is rule-based** (regex) -- works on all iOS versions
7. **AI features require iOS 26** + Apple Intelligence -- graceful fallback
8. **Freemium model**: free (local + basic AI) / paid (Whisper + iCloud + advanced AI)
9. **All three entry points** (Siri, widget, in-app) converge to same RecordingView via NotificationCenter
10. **Mood is optional** -- user can always skip

---

## LEARNING RESOURCES (in notes/ folder, git-ignored)

00 - How the app works (layman + technical overview)
01 - Swift and SwiftUI basics (language crash course)
02 - Xcode project structure (what every file means)
03 - SwiftData and persistence (database layer)
04 - Audio recording and playback (AVFoundation)
05 - Speech-to-text (Apple Speech framework)
06 - Siri and widgets (App Intents + WidgetKit)
07 - Build roadmap (step-by-step order)
08 - Journal text processing (filler removal + AI polish)
09 - Competitive landscape (Voca, Echo, HeyDiary, Happens, Audionotes)
10 - Custom wake word (Vocal Shortcuts, Action Button, ONNX models)
11 - Q&A deep dive (Foundation Models limits, Siri adoption, offline)
12 - Build log (what was built and architectural decisions)
