import SwiftUI
import SwiftData

struct JournalEntryView: View {
    // The entry is a SwiftData @Model object. Changes to its properties
    // are automatically persisted -- no manual "save" needed.
    @Bindable var entry: JournalEntry

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var audioPlayer = AudioPlayer()
    @State private var showRawTranscription = false
    @State private var showDeleteConfirmation = false
    @State private var isEditing = false

    private var audioURL: URL {
        AudioRecorder.audioFileURL(for: entry.audioFileName)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header: date, time, mood
                headerSection

                // Audio player
                audioPlayerSection

                // Transcription
                transcriptionSection

                Spacer(minLength: 40)
            }
            .padding()
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        isEditing.toggle()
                    } label: {
                        Label(isEditing ? "Done Editing" : "Edit Text", systemImage: "pencil")
                    }

                    Button {
                        showRawTranscription.toggle()
                    } label: {
                        Label(
                            showRawTranscription ? "Show Cleaned" : "Show Raw",
                            systemImage: "text.quote"
                        )
                    }

                    Divider()

                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete Entry", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Delete Entry?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                deleteEntry()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete the recording and transcription.")
        }
        .onDisappear {
            audioPlayer.stop()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if let mood = entry.mood {
                    Text(mood)
                        .font(.largeTitle)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(DateFormatting.relativeDayString(for: entry.createdAt))
                        .font(.headline)
                    Text(DateFormatting.timeString(for: entry.createdAt))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Text(DateFormatting.durationString(entry.duration))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.secondary.opacity(0.1)))
            }
        }
    }

    // MARK: - Audio Player

    private var audioPlayerSection: some View {
        VStack(spacing: 12) {
            // Progress bar / scrubber
            Slider(
                value: Binding(
                    get: { audioPlayer.currentTime },
                    set: { audioPlayer.seek(to: $0) }
                ),
                in: 0...max(audioPlayer.duration, 0.01) // avoid zero range
            )
            .tint(.accentColor)

            HStack {
                Text(DateFormatting.durationString(audioPlayer.currentTime))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .monospacedDigit()

                Spacer()

                // Play / Pause button
                Button {
                    do {
                        try audioPlayer.togglePlayPause(url: audioURL)
                    } catch {
                        print("Playback error: \(error)")
                    }
                } label: {
                    Image(systemName: audioPlayer.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 44))
                        .foregroundColor(.accentColor)
                }

                Spacer()

                Text(DateFormatting.durationString(audioPlayer.duration > 0 ? audioPlayer.duration : entry.duration))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .monospacedDigit()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemBackground))
        )
    }

    // MARK: - Transcription

    private var transcriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(showRawTranscription ? "Raw Transcription" : "Journal Entry")
                    .font(.headline)
                Spacer()
            }

            if !entry.isTranscribed {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Transcribing your recording...")
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding()
            } else if isEditing {
                // Editable text field
                TextEditor(text: $entry.cleanedTranscription)
                    .font(.body)
                    .frame(minHeight: 200)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.accentColor, lineWidth: 1)
                    )
            } else {
                // Read-only display
                let displayText = showRawTranscription ? entry.rawTranscription : entry.cleanedTranscription
                Text(displayText.isEmpty ? "No transcription available." : displayText)
                    .font(.body)
                    .foregroundColor(displayText.isEmpty ? .secondary : .primary)
                    .textSelection(.enabled) // long-press to copy
            }
        }
    }

    // MARK: - Actions

    private func deleteEntry() {
        // Delete audio file from disk
        let url = audioURL
        try? FileManager.default.removeItem(at: url)

        // Delete from SwiftData
        modelContext.delete(entry)
        dismiss()
    }
}
