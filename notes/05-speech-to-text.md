# 05 - Speech-to-Text (Apple Speech Framework)

## How Speech Recognition Works (Conceptually)

When you speak, your phone captures a stream of audio samples (numbers representing sound waves). Speech recognition turns those numbers into words. Here's what happens inside:

```
Audio samples (numbers)
    ↓
Acoustic model -- maps sound patterns to phonemes
    (phonemes are the smallest units of sound: "th", "uh", "t" in "thought")
    ↓
Language model -- maps phoneme sequences to probable words
    ("th-aw-t" → "thought", not "thawt" or "thoght")
    ↓
Decoder -- picks the most likely sequence of words given context
    ("I had a thought" vs "I had a thot" -- the model knows "thought" is more likely)
    ↓
Text output: "I had a thought about the project"
```

Apple's on-device model (available since iOS 13, significantly improved in iOS 17) runs entirely on the phone's Neural Engine -- a dedicated AI chip. No internet needed. Your audio never leaves the device.

---

## The Speech Framework

Apple provides the **Speech** framework with two key classes:

| Class | Purpose |
|-------|---------|
| `SFSpeechRecognizer` | The speech recognition engine |
| `SFSpeechURLRecognitionRequest` | A request to transcribe an audio file |
| `SFSpeechAudioBufferRecognitionRequest` | A request to transcribe live audio (streaming) |

For our app, we'll use `SFSpeechURLRecognitionRequest` -- we record first, then transcribe the saved file. This is simpler and more reliable than live streaming transcription.

---

## Permissions

Speech recognition requires its own permission, separate from the microphone:

```swift
import Speech

func requestSpeechPermission() async -> Bool {
    let status = SFSpeechRecognizer.authorizationStatus()

    switch status {
    case .authorized:
        return true
    case .denied, .restricted:
        return false
    case .notDetermined:
        return await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    @unknown default:
        return false
    }
}
```

The permission dialog looks like:

```
"ThoughtDrop" Would Like to Access Speech Recognition

ThoughtDrop needs speech recognition to transcribe your recordings.

[Don't Allow]  [OK]
```

Like the microphone permission, this string comes from `Info.plist`:

```xml
<key>NSSpeechRecognitionUsageDescription</key>
<string>ThoughtDrop needs speech recognition to transcribe your recordings.</string>
```

**Why two permissions?** Microphone access and speech recognition are separate privacy concerns. Microphone captures raw audio. Speech recognition processes that audio through Apple's ML models (which could theoretically send data to Apple for processing, though on-device mode doesn't). Apple keeps them separate so users have granular control.

---

## Our Transcription Service

```swift
import Speech
import Foundation

class TranscriptionService {

    private let recognizer: SFSpeechRecognizer?           // 1

    init() {
        recognizer = SFSpeechRecognizer(locale: Locale.current)  // 2
    }

    var isAvailable: Bool {
        recognizer?.isAvailable ?? false                  // 3
    }

    func transcribe(audioURL: URL) async throws -> String {
        guard let recognizer = recognizer,                // 4
              recognizer.isAvailable else {
            throw TranscriptionError.recognizerUnavailable
        }

        let request = SFSpeechURLRecognitionRequest(url: audioURL)  // 5
        request.requiresOnDeviceRecognition = true        // 6
        request.shouldReportPartialResults = false        // 7

        let result = try await recognizer.recognitionTask(with: request)  // 8

        return result.bestTranscription.formattedString   // 9
    }
}

enum TranscriptionError: LocalizedError {
    case recognizerUnavailable

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return "Speech recognition is not available on this device."
        }
    }
}
```

**Line by line:**

1. `private let recognizer: SFSpeechRecognizer?` -- the recognition engine. Optional because it can fail to initialize (e.g., unsupported locale).

2. `SFSpeechRecognizer(locale: Locale.current)` -- creates a recognizer for the user's current language/region. If the user's phone is set to English (US), this creates an English recognizer. `Locale.current` automatically detects this.

3. `.isAvailable` -- checks if the recognizer is ready. It can become unavailable if the device is low on resources or the on-device model isn't downloaded yet.

4. `guard let recognizer = recognizer` -- safely unwrap the optional. If the recognizer is nil or unavailable, throw an error immediately. The `guard` pattern exits early on failure -- the rest of the function can assume `recognizer` is valid.

5. `SFSpeechURLRecognitionRequest(url: audioURL)` -- creates a transcription request for a specific audio file. You give it the URL of the `.m4a` file, and it reads and processes it.

6. `request.requiresOnDeviceRecognition = true` -- forces on-device processing. Without this, iOS might send audio to Apple's servers for better accuracy. We force on-device for:
   - **Privacy**: audio never leaves the phone
   - **Speed**: no network latency
   - **Offline**: works without internet

7. `request.shouldReportPartialResults = false` -- we only want the final result, not intermediate guesses. Since we're transcribing a completed recording (not live audio), partial results would just add unnecessary callbacks.

8. `try await recognizer.recognitionTask(with: request)` -- the actual transcription call. This is an async operation that:
   - Loads the audio file
   - Feeds it through the speech recognition ML model
   - Returns when processing is complete
   - Can throw if the audio is corrupted, too short, or in an unsupported format

9. `result.bestTranscription.formattedString` -- the recognition result contains multiple possible transcriptions ranked by confidence. `.bestTranscription` is the most likely one. `.formattedString` gives you the text with proper capitalization and spacing.

---

## What the Result Object Looks Like

```swift
let result: SFSpeechRecognitionResult

// The best transcription
result.bestTranscription.formattedString
// "Today I had a really great idea about the new project"

// All possible transcriptions (ranked by confidence)
result.transcriptions[0].formattedString  // "Today I had a really great idea..."
result.transcriptions[1].formattedString  // "Today I add a really great idea..." (less likely)

// Individual segments (words with timestamps!)
result.bestTranscription.segments[0].substring    // "Today"
result.bestTranscription.segments[0].timestamp    // 0.5 (seconds into the audio)
result.bestTranscription.segments[0].confidence   // 0.95 (95% confident)
result.bestTranscription.segments[0].duration     // 0.3 (word lasted 0.3 seconds)

// Is the result final or partial?
result.isFinal  // true (we set shouldReportPartialResults = false)
```

The segments are interesting -- each word has a timestamp (when in the audio it was spoken) and a confidence score. We could use this in the future for features like "tap a word to jump to that point in the audio."

---

## On-Device vs Server-Based Recognition

| Feature | On-Device | Server-Based |
|---------|-----------|-------------|
| Privacy | Audio stays on phone | Audio sent to Apple |
| Internet | Not required | Required |
| Speed | Fast (no network latency) | Variable (depends on connection) |
| Accuracy | Good (improved in iOS 17+) | Slightly better |
| Audio length | No practical limit | 1-minute limit per request |
| Languages | Most major languages | More languages available |

On-device is the right default for a journaling app. Privacy matters (these are personal thoughts), offline support matters (you might journal on a plane), and accuracy is good enough for clear speech.

---

## Handling Transcription in the App Flow

Here's how transcription fits into the recording lifecycle:

```
1. User taps record
   → AVAudioRecorder starts
   → JournalEntry created with isTranscribed = false

2. User taps stop
   → AVAudioRecorder stops → .m4a file saved
   → Entry appears in feed with "Transcribing..." placeholder

3. Transcription begins (background)
   → SFSpeechURLRecognitionRequest processes the .m4a file
   → Takes 1-5 seconds typically

4. Transcription completes
   → entry.transcription = result text
   → entry.isTranscribed = true
   → Feed updates automatically (SwiftData + SwiftUI binding)
```

Transcription happens **after** recording stops, not during. This is simpler and avoids the complexity of managing a live audio stream and recognition simultaneously. The user sees "Transcribing..." for a few seconds, then the text appears.

---

## Error Handling

Speech recognition can fail for several reasons:

```swift
func transcribe(audioURL: URL) async throws -> String {
    do {
        let result = try await recognizer.recognitionTask(with: request)
        return result.bestTranscription.formattedString
    } catch {
        // Common errors:
        // - Audio file too short (< 0.5 seconds)
        // - Audio is silence (no speech detected)
        // - On-device model not downloaded yet
        // - User revoked speech permission mid-transcription
        // - Device is out of memory
        print("Transcription failed: \(error.localizedDescription)")
        throw error
    }
}
```

In the UI, we'll handle failures gracefully: show the audio entry with a "Transcription failed -- tap to retry" message. The audio is always saved regardless of transcription success.

---

## Future: OpenAI Whisper (Paid Tier)

For the paid tier, we'll add an alternative transcription service using OpenAI's Whisper API. Both services will conform to the same protocol:

```swift
protocol TranscriptionProvider {
    func transcribe(audioURL: URL) async throws -> String
    var isAvailable: Bool { get }
}

// Apple Speech (free)
class AppleTranscriptionService: TranscriptionProvider { ... }

// OpenAI Whisper (paid)
class WhisperTranscriptionService: TranscriptionProvider { ... }
```

The protocol pattern means the rest of the app doesn't care which engine is being used. Swap one for the other and nothing else changes. This is called the **Strategy Pattern** -- one of the most useful design patterns in software engineering.

---

## Key Takeaways

1. Apple's Speech framework runs on-device -- free, private, offline, no API keys needed
2. `SFSpeechRecognizer` is the engine, `SFSpeechURLRecognitionRequest` processes audio files
3. Speech recognition needs its own permission, separate from microphone access
4. `requiresOnDeviceRecognition = true` keeps audio on the phone
5. Transcription happens after recording stops -- simpler, more reliable
6. Results include word-level timestamps and confidence scores
7. We use a protocol so Apple Speech and Whisper are interchangeable (Strategy Pattern)
8. Always save the audio first -- transcription can fail, but the recording should never be lost
