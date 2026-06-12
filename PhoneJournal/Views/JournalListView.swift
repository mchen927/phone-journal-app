import SwiftUI
import SwiftData

struct JournalListView: View {
    // @Query fetches all JournalEntry objects from SwiftData, sorted newest first.
    // This is LIVE -- when entries are added/deleted, the view auto-updates.
    @Query(sort: \JournalEntry.createdAt, order: .reverse)
    private var entries: [JournalEntry]

    @Environment(\.modelContext) private var modelContext

    @State private var showRecording = false

    private var groupedEntries: [(date: Date, entries: [JournalEntry])] {
        DateFormatting.groupByDay(entries)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if entries.isEmpty {
                emptyStateView
            } else {
                journalFeed
            }

            // Floating record button
            recordButton
        }
        .navigationTitle("Journal")
        .fullScreenCover(isPresented: $showRecording) {
            RecordingView(isPresented: $showRecording)
        }
    }

    // MARK: - Journal Feed

    private var journalFeed: some View {
        ScrollView {
            // Streak banner
            streakBanner

            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                ForEach(groupedEntries, id: \.date) { group in
                    Section {
                        ForEach(group.entries) { entry in
                            NavigationLink(value: entry) {
                                EntryCardView(entry: entry)
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        sectionHeader(for: group.date)
                    }
                }
            }
        }
        .navigationDestination(for: JournalEntry.self) { entry in
            JournalEntryView(entry: entry)
        }
    }

    // MARK: - Streak Banner

    private var streakBanner: some View {
        let streak = StreakCalculator.currentStreak(entries: entries)
        return Group {
            if streak > 0 {
                HStack(spacing: 12) {
                    Text("🔥")
                        .font(.title)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(streak) day streak")
                            .font(.headline)
                        Text("Keep it going!")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.orange.opacity(0.1))
                )
                .padding(.horizontal)
                .padding(.top, 8)
            }
        }
    }

    // MARK: - Section Header

    private func sectionHeader(for date: Date) -> some View {
        HStack {
            Text(DateFormatting.relativeDayString(for: date))
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "mic.circle")
                .font(.system(size: 72))
                .foregroundColor(.secondary.opacity(0.5))

            Text("Your journal is empty")
                .font(.title2)
                .fontWeight(.medium)

            Text("Tap the button below or say\n\"Hey Siri, journal a thought\"")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    // MARK: - Floating Record Button

    private var recordButton: some View {
        Button {
            showRecording = true
        } label: {
            Image(systemName: "mic.fill")
                .font(.title2)
                .foregroundColor(.white)
                .frame(width: 60, height: 60)
                .background(Color.accentColor)
                .clipShape(Circle())
                .shadow(color: Color.accentColor.opacity(0.4), radius: 8, y: 4)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 20)
    }
}

// MARK: - Entry Card

struct EntryCardView: View {
    let entry: JournalEntry

    var body: some View {
        HStack(spacing: 14) {
            // Mood emoji or default icon
            if let mood = entry.mood {
                Text(mood)
                    .font(.title2)
            } else {
                Image(systemName: "waveform")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                // Time
                Text(DateFormatting.timeString(for: entry.createdAt))
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                // Transcription preview
                if entry.isTranscribed {
                    Text(entry.cleanedTranscription.isEmpty ? "No transcription" : entry.cleanedTranscription)
                        .font(.body)
                        .lineLimit(2)
                        .foregroundColor(.primary)
                } else {
                    Text("Transcribing...")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .italic()
                }
            }

            Spacer()

            // Duration badge
            Text(DateFormatting.durationString(entry.duration))
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(Color.secondary.opacity(0.1))
                )
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }
}

#Preview {
    NavigationStack {
        JournalListView()
    }
    .modelContainer(for: JournalEntry.self, inMemory: true)
}
