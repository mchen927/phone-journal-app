import Speech
import Foundation

class TranscriptionService {

    // SFSpeechRecognizer is the speech recognition engine.
    // It's optional because initialization can fail for unsupported locales.
    private let recognizer: SFSpeechRecognizer?

    init() {
        // Locale.current = the user's language/region (e.g., en-US).
        // The recognizer automatically uses the right language model.
        recognizer = SFSpeechRecognizer(locale: Locale.current)
    }

    var isAvailable: Bool {
        recognizer?.isAvailable ?? false
    }

    // MARK: - Permissions

    // Speech recognition needs its own permission, separate from the microphone.
    func requestPermission() async -> Bool {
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

    // MARK: - Transcription

    // Takes an audio file URL and returns the transcribed text.
    // This is an async operation -- typically takes 1-5 seconds.
    func transcribe(audioURL: URL) async throws -> String {
        guard let recognizer = recognizer, recognizer.isAvailable else {
            throw TranscriptionError.recognizerUnavailable
        }

        // SFSpeechURLRecognitionRequest processes a saved audio file.
        let request = SFSpeechURLRecognitionRequest(url: audioURL)

        // Force on-device processing: audio never leaves the phone.
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }

        // We only want the final result, not partial guesses.
        request.shouldReportPartialResults = false

        // Use the new async API (iOS 16+) instead of the older delegate-based approach.
        let result = try await recognizer.recognitionTask(with: request)

        return result.bestTranscription.formattedString
    }
}

// MARK: - Errors

enum TranscriptionError: LocalizedError {
    case recognizerUnavailable
    case noResult

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return "Speech recognition is not available. Check Settings > Privacy > Speech Recognition."
        case .noResult:
            return "Could not transcribe the audio. The recording may be too short or too noisy."
        }
    }
}
