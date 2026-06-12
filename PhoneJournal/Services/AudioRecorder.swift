import AVFoundation
import Foundation

// @Observable makes this class reactive -- any SwiftUI view reading its
// properties will automatically re-render when they change.
@Observable
class AudioRecorder: NSObject {
    // NSObject is required because AVAudioRecorder uses Objective-C patterns under the hood.

    private var recorder: AVAudioRecorder?
    private var timer: Timer?

    // Public state that views read to drive UI changes
    var isRecording = false
    var currentTime: TimeInterval = 0
    var audioLevels: [Float] = []

    private let maxWaveformBars = 50

    // MARK: - Audio Session

    // Configures the system audio session. Must be called before any recording.
    // The audio session tells iOS how our app wants to use audio and how to
    // interact with other apps (e.g., should we pause Spotify?).
    func setupAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        // .playAndRecord = we both record (mic) and play (speaker).
        // .defaultToSpeaker = route playback through the main speaker, not the earpiece.
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)
    }

    // MARK: - Permissions

    // Requests microphone access. Returns true if granted.
    // iOS shows a system dialog the first time. If denied, we can't ask again.
    func requestPermission() async -> Bool {
        let status = AVAudioSession.sharedInstance().recordPermission
        switch status {
        case .granted:
            return true
        case .denied:
            return false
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

    // MARK: - Recording

    func startRecording(to url: URL) throws {
        // Audio format settings: AAC codec in an MPEG-4 container (.m4a)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),       // AAC codec -- good quality, small files
            AVSampleRateKey: 44100,                          // 44.1 kHz -- CD quality
            AVNumberOfChannelsKey: 1,                        // mono -- voice doesn't need stereo
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        recorder = try AVAudioRecorder(url: url, settings: settings)
        // Enable metering so we can read audio levels for the waveform visualization.
        recorder?.isMeteringEnabled = true
        recorder?.record()

        isRecording = true
        currentTime = 0
        audioLevels = []
        startTimer()
    }

    func stopRecording() -> TimeInterval {
        let duration = recorder?.currentTime ?? 0
        recorder?.stop()
        recorder = nil
        isRecording = false
        stopTimer()
        return duration
    }

    func cancelRecording(url: URL) {
        recorder?.stop()
        recorder = nil
        isRecording = false
        stopTimer()
        // Clean up the partially recorded file
        try? FileManager.default.removeItem(at: url)
    }

    // MARK: - Audio Levels (for waveform)

    // Returns normalized audio power from 0.0 (silence) to 1.0 (max).
    // Called by the timer to feed the waveform visualization.
    func getAudioLevel() -> Float {
        guard let recorder = recorder else { return 0 }
        recorder.updateMeters()
        // averagePower returns decibels: -160 (silence) to 0 (max).
        let rawPower = recorder.averagePower(forChannel: 0)
        let minDb: Float = -50
        // Normalize to 0.0-1.0 range
        let level = max(0, (rawPower - minDb) / (0 - minDb))
        return level
    }

    // MARK: - Timer

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.currentTime = self.recorder?.currentTime ?? 0

            let level = self.getAudioLevel()
            self.audioLevels.append(level)
            if self.audioLevels.count > self.maxWaveformBars {
                self.audioLevels.removeFirst()
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - File Management

    static func getAudioDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioDir = docs.appendingPathComponent("audio")
        if !FileManager.default.fileExists(atPath: audioDir.path) {
            try? FileManager.default.createDirectory(at: audioDir, withIntermediateDirectories: true)
        }
        return audioDir
    }

    static func audioFileURL(for fileName: String) -> URL {
        getAudioDirectory().appendingPathComponent(fileName)
    }

    static func generateFileName() -> String {
        "\(UUID().uuidString).m4a"
    }
}
