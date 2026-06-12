import SwiftUI
import SwiftData
import AVFoundation
import CoreMedia

struct RecordingView: View {
    // @Binding lets this view control the parent's showRecording state.
    // When we set isPresented = false, the parent dismisses this modal.
    @Binding var isPresented: Bool

    @Environment(\.modelContext) private var modelContext

    @State private var recorder = AudioRecorder()
    @State private var transcriptionService = TranscriptionService()
    @State private var recordingState: RecordingState = .idle
    @State private var audioFileName = ""
    @State private var audioURL: URL?
    @State private var errorMessage: String?
    @State private var selectedMood: String?
    @State private var showMoodPicker = false

    private let moods = [
        ("😊", "Good"),
        ("😌", "Calm"),
        ("🤔", "Thoughtful"),
        ("😤", "Frustrated"),
        ("😔", "Down"),
        ("😴", "Tired"),
        ("🔥", "Motivated"),
        ("😰", "Anxious"),
    ]

    enum RecordingState {
        case idle
        case recording
        case saving
    }

    var body: some View {
        ZStack {
            // Full-screen dark background
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar with cancel button
                topBar

                Spacer()

                // Main content area
                if showMoodPicker {
                    moodPickerView
                } else {
                    recordingContent
                }

                Spacer()
            }
        }
        .onAppear {
            startRecordingOnAppear()
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button("Cancel") {
                cancelRecording()
            }
            .foregroundColor(.secondary)

            Spacer()

            if recordingState == .recording {
                // Live elapsed time
                Text(DateFormatting.durationString(recorder.currentTime))
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundColor(.red)
            }

            Spacer()

            // Invisible spacer to balance the cancel button
            Text("Cancel").opacity(0)
        }
        .padding(.horizontal)
        .padding(.top, 16)
    }

    // MARK: - Recording Content

    private var recordingContent: some View {
        VStack(spacing: 40) {
            // Status text
            Text(statusText)
                .font(.title2)
                .fontWeight(.medium)
                .foregroundColor(.primary)

            // Waveform visualization
            waveformView
                .frame(height: 100)
                .padding(.horizontal, 32)

            // Big mic button
            micButton

            // Hint text
            Text(hintText)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Waveform

    private var waveformView: some View {
        HStack(spacing: 3) {
            ForEach(0..<50, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(recordingState == .recording ? Color.red : Color.secondary.opacity(0.3))
                    .frame(width: 4, height: barHeight(for: index))
                    .animation(.easeInOut(duration: 0.1), value: recorder.audioLevels)
            }
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        guard recordingState == .recording, index < recorder.audioLevels.count else {
            // Idle state: show flat bars
            return 4
        }
        let level = CGFloat(recorder.audioLevels[index])
        return max(4, level * 80)
    }

    // MARK: - Mic Button

    private var micButton: some View {
        Button(action: handleMicTap) {
            ZStack {
                // Pulsing ring (only when recording)
                if recordingState == .recording {
                    Circle()
                        .stroke(Color.red.opacity(0.3), lineWidth: 2)
                        .frame(width: 110, height: 110)
                        .scaleEffect(recordingState == .recording ? 1.3 : 1.0)
                        .opacity(recordingState == .recording ? 0 : 1)
                        .animation(
                            .easeInOut(duration: 1.0).repeatForever(autoreverses: false),
                            value: recordingState
                        )
                }

                Circle()
                    .fill(recordingState == .recording ? Color.red : Color.accentColor)
                    .frame(width: 88, height: 88)
                    .shadow(color: (recordingState == .recording ? Color.red : Color.accentColor).opacity(0.4), radius: 12)

                Image(systemName: recordingState == .recording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.white)
            }
        }
        .disabled(recordingState == .saving)
    }

    // MARK: - Mood Picker

    private var moodPickerView: some View {
        VStack(spacing: 24) {
            Text("How are you feeling?")
                .font(.title2)
                .fontWeight(.medium)

            // 2-row grid of mood options
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                ForEach(moods, id: \.0) { emoji, label in
                    Button {
                        selectedMood = emoji
                    } label: {
                        VStack(spacing: 6) {
                            Text(emoji)
                                .font(.system(size: 36))
                            Text(label)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedMood == emoji ? Color.accentColor.opacity(0.15) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(selectedMood == emoji ? Color.accentColor : Color.clear, lineWidth: 2)
                        )
                    }
                }
            }
            .padding(.horizontal)

            HStack(spacing: 16) {
                Button("Skip") {
                    saveEntry(mood: nil)
                }
                .foregroundColor(.secondary)

                Button("Save") {
                    saveEntry(mood: selectedMood)
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedMood == nil)
            }
            .padding(.top, 8)
        }
    }

    // MARK: - Computed Properties

    private var statusText: String {
        switch recordingState {
        case .idle: return "Tap to start recording"
        case .recording: return "Listening..."
        case .saving: return "Saving..."
        }
    }

    private var hintText: String {
        switch recordingState {
        case .idle: return "Speak your thoughts freely"
        case .recording: return "Tap the button to stop"
        case .saving: return "Processing your entry"
        }
    }

    // MARK: - Actions

    private func startRecordingOnAppear() {
        Task {
            let micGranted = await recorder.requestPermission()
            guard micGranted else {
                errorMessage = "Microphone access is required. Go to Settings > Privacy > Microphone to enable it."
                return
            }

            do {
                try recorder.setupAudioSession()
                let fileName = AudioRecorder.generateFileName()
                let url = AudioRecorder.audioFileURL(for: fileName)
                audioFileName = fileName
                audioURL = url
                try recorder.startRecording(to: url)
                recordingState = .recording
            } catch {
                errorMessage = "Failed to start recording: \(error.localizedDescription)"
            }
        }
    }

    private func handleMicTap() {
        switch recordingState {
        case .idle:
            startRecordingOnAppear()
        case .recording:
            let duration = recorder.stopRecording()
            guard duration > 0.5 else {
                // Too short -- discard
                if let url = audioURL {
                    try? FileManager.default.removeItem(at: url)
                }
                recordingState = .idle
                return
            }
            recordingState = .saving
            showMoodPicker = true
        case .saving:
            break
        }
    }

    private func cancelRecording() {
        if recordingState == .recording, let url = audioURL {
            recorder.cancelRecording(url: url)
        }
        isPresented = false
    }

    private func saveEntry(mood: String?) {
        guard let url = audioURL else { return }

        let duration = recorder.isRecording ? recorder.stopRecording() : 0

        // Create the entry immediately so it shows in the feed.
        let entry = JournalEntry(audioFileName: audioFileName, duration: duration > 0 ? duration : getDuration(url: url))
        entry.mood = mood
        modelContext.insert(entry)

        // Update the widget with this new entry's preview data
        WidgetHelper.updateWidgetData(
            lastEntryPreview: "Transcribing...",
            lastEntryTime: entry.createdAt,
            currentStreak: 0
        )

        // Transcribe in the background.
        let entryID = entry.id
        Task {
            await transcribeAndUpdate(audioURL: url, entryID: entryID)
        }

        isPresented = false
    }

    private func getDuration(url: URL) -> TimeInterval {
        let asset = AVURLAsset(url: url)
        return CMTimeGetSeconds(asset.duration)
    }

    private func transcribeAndUpdate(audioURL: URL, entryID: UUID) async {
        let speechGranted = await transcriptionService.requestPermission()
        guard speechGranted else { return }

        do {
            let rawText = try await transcriptionService.transcribe(audioURL: audioURL)
            let cleanedText = TextProcessor.cleanTranscription(rawText)

            await MainActor.run {
                // Fetch the entry from the context and update it.
                let descriptor = FetchDescriptor<JournalEntry>(
                    predicate: #Predicate { $0.id == entryID }
                )
                if let entry = try? modelContext.fetch(descriptor).first {
                    entry.rawTranscription = rawText
                    entry.cleanedTranscription = cleanedText
                    entry.isTranscribed = true

                    // Update widget with actual transcription text
                    let preview = String(cleanedText.prefix(100))
                    WidgetHelper.updateWidgetData(
                        lastEntryPreview: preview,
                        lastEntryTime: entry.createdAt,
                        currentStreak: 0
                    )
                }
            }
        } catch {
            print("Transcription failed: \(error.localizedDescription)")
            await MainActor.run {
                let descriptor = FetchDescriptor<JournalEntry>(
                    predicate: #Predicate { $0.id == entryID }
                )
                if let entry = try? modelContext.fetch(descriptor).first {
                    entry.rawTranscription = "Transcription failed. Tap to retry."
                    entry.cleanedTranscription = "Transcription failed. Tap to retry."
                    entry.isTranscribed = true
                }
            }
        }
    }
}
