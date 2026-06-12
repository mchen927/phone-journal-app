# 00 - How the App Works (The Full Picture)

## The Problem

You have a thought. You want to write it down. But to do that today, you have to:

1. Unlock your phone
2. Open Notes / Notion / whatever
3. Create a new entry
4. Type out the date and time
5. Type out your thought

By step 3, you've already lost motivation. The thought is gone.

## The Solution

Our app -- **ThoughtDrop** (working title) -- removes every single one of those steps. Instead:

1. You say "Hey Siri, journal a thought" (or tap a widget on your home screen)
2. You talk
3. You're done

That's it. The app records your voice, converts it to text, stamps it with the date and time, and saves everything. You never type. You never manually open anything. You never write dates.

---

## How It Works Technically (Layman's Version)

Think of the app as three machines working together:

### Machine 1: The Tape Recorder
When you start talking, your phone's microphone captures the sound waves from your voice and saves them as a digital audio file (like a voice memo). This file is stored on your phone in a format called `.m4a` (a compressed audio format that sounds good but doesn't eat up storage).

### Machine 2: The Transcriber
At the same time as recording, your phone's built-in speech recognition engine (the same brain that powers Siri) listens to the audio and converts your spoken words into text. This happens **on your phone** -- your audio never leaves your device. It's private by default.

### Machine 3: The Filing Cabinet
Once you stop recording, both the audio file and the text get packaged up with an automatic timestamp (the exact date and time you started recording) and saved into a local database on your phone. Think of this like a filing cabinet inside your phone that only this app can access.

---

## How It Works Technically (Developer Version)

Here's what's actually happening under the hood, layer by layer:

### The Tech Stack

| Layer | Technology | What It Does |
|-------|-----------|--------------|
| UI Framework | **SwiftUI** | Builds all the screens (buttons, lists, animations) |
| Data Storage | **SwiftData** | Saves journal entries to a local database on the phone |
| Audio Recording | **AVFoundation** | Records microphone input and saves `.m4a` files |
| Audio Playback | **AVFoundation** | Plays back saved recordings |
| Speech-to-Text | **Speech Framework** (`SFSpeechRecognizer`) | Converts spoken audio to text strings |
| Siri Integration | **App Intents** | Lets users say "Hey Siri, journal a thought" |
| Widget | **WidgetKit** | Puts a "tap to record" button on the home/lock screen |

### The Data Flow

Here's what happens from the moment you say "Hey Siri, journal a thought" to the entry appearing in your journal:

```
Step 1: TRIGGER
  User says "Hey Siri, journal a thought"
  → iOS hears the wake word ("Hey Siri")
  → iOS matches "journal a thought" to our App Intent
  → iOS launches our app and navigates to RecordingView

Step 2: RECORDING STARTS
  → App requests microphone permission (first time only)
  → AVAudioRecorder starts capturing microphone input
  → Audio is encoded as AAC format, saved to a temp .m4a file
  → A Date() object is created (this is the timestamp -- auto-captured)
  → UI shows a pulsing mic icon, a live waveform, and a timer

Step 3: USER SPEAKS
  → Sound waves hit the microphone
  → The microphone converts analog sound to digital samples (44,100 samples per second)
  → AVAudioRecorder writes these samples to the .m4a file in real-time

Step 4: USER STOPS
  → User taps the stop button
  → AVAudioRecorder.stop() is called
  → The .m4a file is finalized and moved to permanent storage (app's Documents folder)

Step 5: TRANSCRIPTION
  → The saved .m4a file is handed to SFSpeechRecognizer
  → SFSpeechRecognizer loads Apple's on-device speech model
  → The model processes the audio and returns a string of text
  → The text is the transcription of what the user said

Step 6: SAVE
  → A new JournalEntry object is created with:
      - id: a unique identifier (UUID)
      - createdAt: the timestamp from Step 2
      - transcription: the text from Step 5
      - audioFileName: the name of the .m4a file from Step 4
      - duration: how long the recording was
  → SwiftData inserts this object into the local SQLite database
  → The journal feed updates automatically (SwiftData + SwiftUI binding)

Step 7: DONE
  → User sees their new entry at the top of the journal feed
  → They can tap it to replay the audio or edit the transcription
```

### Where Things Live on the Phone

```
Your iPhone
├── App Sandbox (private to our app, no other app can see this)
│   ├── Documents/
│   │   └── audio/
│   │       ├── 550e8400-e29b-41d4-a716-446655440000.m4a  (audio file 1)
│   │       ├── 6ba7b810-9dad-11d1-80b4-00c04fd430c8.m4a  (audio file 2)
│   │       └── ...
│   └── Library/
│       └── Application Support/
│           └── default.store  (SwiftData SQLite database)
```

Every iOS app gets its own "sandbox" -- a private folder that only that app can read/write to. Audio files go in the Documents folder. The database (where entry metadata lives) is managed by SwiftData automatically.

### The Three Entry Points

**1. Siri Shortcut (voice activation)**
- Uses the **App Intents** framework (new as of iOS 16)
- We define a `RecordJournalIntent` struct that tells iOS: "this app can handle the phrase 'journal a thought'"
- When Siri hears that phrase, it launches our app and tells it to open the recording screen
- The user never touches their phone

**2. Home Screen Widget (one tap)**
- Uses **WidgetKit** framework
- A small widget sits on the home screen showing a mic icon
- Tapping it opens a deep link URL (`phonejournal://record`)
- Our app intercepts that URL and navigates to the recording screen
- One tap, zero navigation

**3. Open the App (manual)**
- User opens the app normally
- Lands on the journal feed
- Taps a floating "+" or mic button to start recording
- Most friction of the three, but still simple

---

## The Freemium Model

**Free Tier:**
- Apple Speech transcription (on-device, private, free)
- Local storage only (entries live on your phone)
- All core features (record, transcribe, playback, edit, Siri, widget)

**Paid Tier (future):**
- OpenAI Whisper transcription (cloud-based, more accurate in noisy environments)
- iCloud sync (access your journal on iPhone, iPad, and Mac)
- Search across all entries
- Export (text and audio)

---

## Key Concepts You'll Learn Building This

1. **Swift** -- Apple's programming language (like Python or JavaScript, but for Apple devices)
2. **SwiftUI** -- Apple's UI framework (how you build screens, buttons, lists)
3. **SwiftData** -- Apple's data persistence framework (how you save things to disk)
4. **AVFoundation** -- Apple's audio/video framework (how you record and play sound)
5. **Speech Framework** -- Apple's speech recognition (how you turn voice into text)
6. **App Intents** -- Apple's Siri integration (how you make Siri do custom things)
7. **WidgetKit** -- Apple's widget framework (how you make home screen widgets)
8. **Xcode** -- Apple's IDE (the app you use to write, build, and test iOS apps)

Each of these has its own dedicated notes file in this folder. Read them in order.
