import AVFoundation
import Foundation

@Observable
class AudioPlayer: NSObject, AVAudioPlayerDelegate {
    // AVAudioPlayerDelegate lets us receive a callback when playback finishes.
    // The delegate pattern is Objective-C's version of callbacks/listeners.

    private var player: AVAudioPlayer?
    private var timer: Timer?

    var isPlaying = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0

    // MARK: - Playback Controls

    func play(url: URL) throws {
        // If already playing something, stop it first.
        stop()

        // AVAudioPlayer loads the entire audio file into memory.
        // For our short voice recordings this is fine. For long files
        // you'd use AVPlayer (streaming player) instead.
        player = try AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        duration = player?.duration ?? 0
        player?.play()
        isPlaying = true
        startTimer()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        stopTimer()
    }

    func resume() {
        player?.play()
        isPlaying = true
        startTimer()
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        stopTimer()
    }

    func togglePlayPause(url: URL) throws {
        if isPlaying {
            pause()
        } else if player != nil {
            resume()
        } else {
            try play(url: url)
        }
    }

    // Seek to a specific time (powers the scrubber/slider UI).
    func seek(to time: TimeInterval) {
        player?.currentTime = time
        currentTime = time
    }

    // MARK: - AVAudioPlayerDelegate

    // Called automatically when the audio reaches the end.
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        isPlaying = false
        currentTime = 0
        stopTimer()
    }

    // MARK: - Timer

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
