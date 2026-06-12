# 04 - Audio Recording and Playback (AVFoundation)

## What is AVFoundation?

AVFoundation is Apple's framework for working with audio and video. It handles:

- Recording audio from the microphone
- Playing audio files
- Audio session management (how your app interacts with the system's audio)
- Video capture and playback (we won't use this)

It's been around since iOS 3 (2009), so it's battle-tested and reliable.

---

## How Digital Audio Works (60-Second Primer)

When you speak into a microphone:

```
Your voice (analog sound waves)
    ↓
Microphone converts air pressure changes into electrical signals
    ↓
ADC (Analog-to-Digital Converter) samples the signal
    ↓  44,100 times per second (44.1 kHz) for high quality
    ↓  Each sample is a number representing the amplitude (loudness)
    ↓
Raw digital audio (PCM) -- a huge list of numbers
    ↓
Encoder compresses it into a format like AAC (.m4a)
    ↓
Saved as a file on disk
```

**Key terms:**
- **Sample rate**: how many times per second the audio is measured. 44,100 Hz (CD quality) or 48,000 Hz (video standard). We'll use 44,100 Hz.
- **Bit depth**: how many bits per sample. 16-bit is standard (65,536 possible amplitude levels).
- **Channels**: 1 = mono (one mic), 2 = stereo (left + right). We use mono -- it's voice, not music.
- **Codec**: the compression algorithm. AAC (Advanced Audio Coding) gives good quality at small file sizes. A 1-minute AAC recording at reasonable quality is about 500KB-1MB.

---

## Audio Session (The Traffic Cop)

Before recording or playing audio, you must configure the **audio session**. This tells iOS how your app wants to use audio and how it should interact with other apps:

```swift
import AVFoundation

func configureAudioSession() throws {
    let session = AVAudioSession.sharedInstance()          // 1
    try session.setCategory(.playAndRecord,                // 2
                           mode: .default,                  // 3
                           options: [.defaultToSpeaker])    // 4
    try session.setActive(true)                            // 5
}
```

**Line by line:**

1. `AVAudioSession.sharedInstance()` -- the audio session is a singleton (one per app). Every audio operation goes through this single object. iOS uses it to coordinate audio between all running apps.

2. `.setCategory(.playAndRecord)` -- tells iOS: "this app both records and plays audio." Other categories include `.playback` (music apps), `.record` (voice recorder only), `.ambient` (background sounds that mix with other audio). The category determines:
   - Whether your audio stops other apps' audio (like pausing Spotify)
   - Whether audio continues when the screen locks
   - Whether the mic is activated

3. `mode: .default` -- standard audio mode. Other modes include `.voiceChat` (optimizes for voice calls), `.measurement` (flat frequency response). Default is fine for us.

4. `options: [.defaultToSpeaker]` -- routes playback to the main speaker instead of the tiny earpiece speaker. Without this, audio plays through the earpiece (the small speaker at the top of the phone you put to your ear during calls).

5. `.setActive(true)` -- activates the session. This is when iOS actually allocates audio hardware resources. It can fail (throws) if another app has exclusive audio access.

### Why Does This Exist?

On a phone, many things want audio simultaneously: your app, Spotify, phone calls, Siri, notifications. The audio session system lets iOS arbitrate. When a phone call comes in, iOS can interrupt your recording gracefully. When you finish recording, iOS can let Spotify resume.

---

## Recording Audio

Here's our `AudioRecorder` service, broken down completely:

```swift
import AVFoundation
import Foundation

@Observable                                            // 1
class AudioRecorder: NSObject {                        // 2
    private var recorder: AVAudioRecorder?             // 3
    var isRecording = false                            // 4
    var currentTime: TimeInterval = 0                  // 5
    private var timer: Timer?                          // 6

    // Start recording to a specific file URL
    func startRecording(to url: URL) throws {
        let settings: [String: Any] = [                // 7
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),  // 8
            AVSampleRateKey: 44100,                    // 9
            AVNumberOfChannelsKey: 1,                  // 10
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue  // 11
        ]

        recorder = try AVAudioRecorder(url: url, settings: settings)  // 12
        recorder?.isMeteringEnabled = true             // 13
        recorder?.record()                             // 14

        isRecording = true
        currentTime = 0
        startTimer()                                   // 15
    }

    func stopRecording() -> TimeInterval {
        let duration = recorder?.currentTime ?? 0      // 16
        recorder?.stop()                               // 17
        recorder = nil                                 // 18
        isRecording = false
        stopTimer()
        return duration
    }

    // Get current audio level (for waveform visualization)
    func getAudioLevel() -> Float {
        recorder?.updateMeters()                       // 19
        return recorder?.averagePower(forChannel: 0) ?? -160  // 20
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in  // 21
            self?.currentTime = self?.recorder?.currentTime ?? 0
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
```

**Line by line:**

1. `@Observable` -- makes this class observable by SwiftUI. When `isRecording` or `currentTime` change, any view reading them re-renders automatically.

2. `NSObject` -- base class required because `AVAudioRecorder` uses Objective-C patterns under the hood. `NSObject` is the root class of the Objective-C class hierarchy. Many Apple frameworks still require it.

3. `private var recorder: AVAudioRecorder?` -- the actual recorder object. Optional because it only exists while recording. `private` means only this class can access it.

4. `var isRecording = false` -- public state that views can read. Drives UI changes (mic button color, etc.).

5. `var currentTime: TimeInterval` -- elapsed recording time in seconds. Updated by the timer. Views read this to show "0:30" on screen.

6. `private var timer: Timer?` -- a repeating timer that updates `currentTime`. We need this because `AVAudioRecorder.currentTime` doesn't push updates -- we have to poll it.

7. `settings` dictionary -- configures the audio format. This is a dictionary of keys → values that tell the recorder exactly how to encode the audio.

8. `AVFormatIDKey: kAudioFormatMPEG4AAC` -- the codec. AAC in an MPEG-4 container (this is what makes it a `.m4a` file). AAC is the standard for Apple devices -- good quality, small files.

9. `AVSampleRateKey: 44100` -- sample rate of 44,100 Hz. This is CD quality and more than sufficient for voice.

10. `AVNumberOfChannelsKey: 1` -- mono recording. Voice doesn't need stereo. This halves the file size compared to stereo.

11. `AVEncoderAudioQualityKey: .high` -- the compression quality. Higher = better audio but larger files. For voice, even `.medium` would be fine, but `.high` is only slightly larger and noticeably clearer.

12. `AVAudioRecorder(url:settings:)` -- creates the recorder. The `url` is where the file will be saved. The `settings` configure the format. This can throw if the settings are invalid or the URL is not writable.

13. `isMeteringEnabled = true` -- enables audio level metering. This lets us read the microphone's loudness in real-time, which we use for the waveform visualization. It costs a tiny bit of CPU, so it's off by default.

14. `.record()` -- starts recording. From this moment, audio is being captured and written to the file.

15. `startTimer()` -- begins a timer that polls `currentTime` every 0.05 seconds (20 times per second, for smooth UI updates).

16. `recorder?.currentTime ?? 0` -- get the final duration before stopping. The `?? 0` provides a default if the recorder is nil.

17. `.stop()` -- stops recording and finalizes the audio file. After this call, the `.m4a` file is complete and playable.

18. `recorder = nil` -- release the recorder from memory. Good practice to clean up resources.

19. `.updateMeters()` -- refreshes the meter values. You must call this before reading power levels.

20. `.averagePower(forChannel: 0)` -- returns the average power (loudness) for channel 0 (our only channel, since we're mono) in decibels. Ranges from -160 dB (silence) to 0 dB (maximum). We'll normalize this to 0.0-1.0 for the waveform.

21. `Timer.scheduledTimer(...)` -- creates a repeating timer. `[weak self]` prevents a retain cycle (a memory leak where the timer keeps the recorder alive forever, and the recorder keeps the timer alive forever). This is a common Swift pattern for timers and closures.

---

## Playing Audio

```swift
import AVFoundation

@Observable
class AudioPlayer: NSObject, AVAudioPlayerDelegate {  // 1
    private var player: AVAudioPlayer?
    var isPlaying = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    private var timer: Timer?

    func play(url: URL) throws {
        player = try AVAudioPlayer(contentsOf: url)    // 2
        player?.delegate = self                        // 3
        duration = player?.duration ?? 0               // 4
        player?.play()                                 // 5
        isPlaying = true
        startTimer()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        stopTimer()
    }

    func seek(to time: TimeInterval) {
        player?.currentTime = time                     // 6
        currentTime = time
    }

    // AVAudioPlayerDelegate -- called when playback finishes
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {  // 7
        isPlaying = false
        currentTime = 0
        stopTimer()
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.currentTime = self?.player?.currentTime ?? 0
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
```

**Key differences from recording:**

1. `AVAudioPlayerDelegate` -- a **delegate protocol**. Delegates are an Objective-C pattern where one object tells another when something happens. Here, `AVAudioPlayer` tells us when playback finishes. We conform to this protocol so we can implement the callback.

2. `AVAudioPlayer(contentsOf: url)` -- loads the audio file into memory and prepares it for playback. Can throw if the file is corrupted or missing.

3. `player?.delegate = self` -- tells the player: "notify me (this AudioPlayer object) when events happen" (like playback finishing).

4. `player?.duration` -- the total length of the audio file in seconds. We use this for the progress scrubber UI.

5. `.play()` -- starts playback through the speaker.

6. `player?.currentTime = time` -- seeking. You can set `currentTime` to any value and the player jumps to that position. This powers the scrubber/slider UI.

7. `audioPlayerDidFinishPlaying` -- the delegate callback. Called automatically when the audio reaches the end. We use it to reset the UI state.

---

## Microphone Permissions

iOS requires explicit user permission for microphone access. The first time you try to record, iOS shows a dialog:

```
"ThoughtDrop" Would Like to Access the Microphone

ThoughtDrop needs microphone access to record your journal entries.

[Don't Allow]  [OK]
```

The message text comes from `Info.plist`. To request permission in code:

```swift
func requestMicrophonePermission() async -> Bool {
    let status = AVAudioSession.sharedInstance().recordPermission

    switch status {
    case .granted:
        return true                    // already have permission
    case .denied:
        return false                   // user said no previously
    case .undetermined:
        return await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    @unknown default:
        return false
    }
}
```

If the user denies permission, you **cannot** ask again (iOS prevents this to stop apps from nagging). You'd need to direct them to Settings > ThoughtDrop > Microphone to re-enable it.

---

## File Management

Audio files are stored in the app's Documents directory:

```swift
func getDocumentsDirectory() -> URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
}

func getAudioDirectory() -> URL {
    let dir = getDocumentsDirectory().appendingPathComponent("audio")
    if !FileManager.default.fileExists(atPath: dir.path) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    return dir
}

func audioFileURL(for fileName: String) -> URL {
    getAudioDirectory().appendingPathComponent(fileName)
}
```

- `FileManager.default` -- the system's file manager singleton. Handles all file/folder operations.
- `.documentDirectory` -- the app's Documents folder. Persists across app launches. Backed up to iCloud (if the user has iCloud backup on).
- We create an `audio` subfolder to keep things organized.
- Audio files are named with the entry's UUID: `550e8400-e29b-41d4-a716-446655440000.m4a`

---

## Audio Levels and Waveform Visualization

For the recording screen's live waveform, we read the microphone's power level:

```swift
// Raw value from AVAudioRecorder: -160 dB (silence) to 0 dB (max)
let rawPower = recorder.averagePower(forChannel: 0)  // e.g., -25.0

// Normalize to 0.0 - 1.0 for UI
let minDb: Float = -60  // treat anything below -60 dB as silence
let normalizedPower = max(0, (rawPower - minDb) / (0 - minDb))
// If rawPower = -25: ((-25) - (-60)) / (0 - (-60)) = 35/60 = 0.58
// If rawPower = -60: ((-60) - (-60)) / (0 - (-60)) = 0/60 = 0.0
// If rawPower = 0:   ((0) - (-60)) / (0 - (-60)) = 60/60 = 1.0
```

This normalized value (0.0 to 1.0) drives the height of waveform bars in the UI. We sample it ~20 times per second and keep a rolling array of the last N values to draw the waveform.

---

## Key Takeaways

1. Configure `AVAudioSession` before any audio operations -- it's the traffic cop for audio on iOS
2. `AVAudioRecorder` records to a file URL with configurable format settings (AAC, 44.1kHz, mono)
3. `AVAudioPlayer` plays from a file URL with seek support for scrubbing
4. Audio levels (in dB) power the waveform visualization
5. Microphone permission is one-shot: if the user denies it, you can't ask again
6. Audio files live in Documents/audio/ and are referenced by filename in SwiftData
7. `@Observable` makes both services reactive -- SwiftUI views update automatically when state changes
