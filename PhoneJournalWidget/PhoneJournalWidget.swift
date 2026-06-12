import WidgetKit
import SwiftUI

// MARK: - Timeline Entry

// The data that the widget displays at a single point in time.
// Widgets are timeline-based: iOS asks "what should I show now?"
struct JournalWidgetEntry: TimelineEntry {
    let date: Date                      // required by TimelineEntry
    let lastEntryPreview: String?
    let lastEntryTime: Date?
    let streak: Int
}

// MARK: - Timeline Provider

// Provides data to the widget. iOS calls these methods to get content.
struct JournalWidgetProvider: TimelineProvider {

    // Placeholder shown while the widget loads for the first time.
    func placeholder(in context: Context) -> JournalWidgetEntry {
        JournalWidgetEntry(
            date: Date(),
            lastEntryPreview: "Tap to record your thoughts...",
            lastEntryTime: nil,
            streak: 0
        )
    }

    // Quick snapshot for the widget gallery (when users browse widgets to add).
    func getSnapshot(in context: Context, completion: @escaping (JournalWidgetEntry) -> Void) {
        let entry = JournalWidgetEntry(
            date: Date(),
            lastEntryPreview: "Today was a good day...",
            lastEntryTime: Date(),
            streak: 5
        )
        completion(entry)
    }

    // The actual data for display. This is the main method.
    func getTimeline(in context: Context, completion: @escaping (Timeline<JournalWidgetEntry>) -> Void) {
        // Read shared data from App Group UserDefaults.
        // The main app writes this whenever a new entry is saved.
        let defaults = UserDefaults(suiteName: "group.com.thoughtdrop.phonejournal")

        let entry = JournalWidgetEntry(
            date: Date(),
            lastEntryPreview: defaults?.string(forKey: "lastEntryPreview"),
            lastEntryTime: defaults?.object(forKey: "lastEntryTime") as? Date,
            streak: defaults?.integer(forKey: "currentStreak") ?? 0
        )

        // .never = don't auto-refresh. The main app triggers refresh manually
        // by calling WidgetCenter.shared.reloadAllTimelines().
        let timeline = Timeline(entries: [entry], policy: .never)
        completion(timeline)
    }
}

// MARK: - Widget Views

// Small widget: mic icon + tap to record
struct SmallWidgetView: View {
    var entry: JournalWidgetEntry

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "mic.circle.fill")
                .font(.system(size: 40))
                .foregroundColor(.accentColor)

            Text("Tap to Record")
                .font(.caption)
                .fontWeight(.semibold)

            if entry.streak > 0 {
                HStack(spacing: 2) {
                    Text("🔥")
                        .font(.caption2)
                    Text("\(entry.streak) day streak")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// Medium widget: mic icon + last entry preview
struct MediumWidgetView: View {
    var entry: JournalWidgetEntry

    var body: some View {
        HStack(spacing: 16) {
            VStack(spacing: 8) {
                Image(systemName: "mic.circle.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.accentColor)
                Text("Record")
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            .frame(width: 80)

            VStack(alignment: .leading, spacing: 6) {
                if let time = entry.lastEntryTime {
                    Text("Last entry \(time, style: .relative) ago")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                if let preview = entry.lastEntryPreview {
                    Text(preview)
                        .font(.caption)
                        .lineLimit(3)
                        .foregroundColor(.primary)
                } else {
                    Text("No entries yet. Tap to start.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                if entry.streak > 0 {
                    HStack(spacing: 2) {
                        Text("🔥")
                            .font(.caption2)
                        Text("\(entry.streak) day streak")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// Lock screen circular widget: just a mic icon
struct LockScreenWidgetView: View {
    var body: some View {
        Image(systemName: "mic.fill")
            .font(.title3)
            .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Widget Definition

struct PhoneJournalWidget: Widget {
    let kind: String = "PhoneJournalWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: JournalWidgetProvider()
        ) { entry in
            SmallWidgetView(entry: entry)
                // Deep link: tapping the widget opens phonejournal://record
                // which ContentView handles via .onOpenURL
                .widgetURL(URL(string: "phonejournal://record"))
        }
        .configurationDisplayName("Quick Record")
        .description("Tap to start a voice journal entry.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
    }
}

// Needed for the widget bundle if adding multiple widgets later
@main
struct PhoneJournalWidgetBundle: WidgetBundle {
    var body: some Widget {
        PhoneJournalWidget()
    }
}
