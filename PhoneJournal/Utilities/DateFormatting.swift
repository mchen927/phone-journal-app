import Foundation

// Helpers for formatting dates in the journal feed and entry detail views.
enum DateFormatting {

    // "Today", "Yesterday", "Monday", or "June 10, 2026"
    static func relativeDayString(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else if isDateInLastWeek(date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE" // "Monday", "Tuesday", etc.
            return formatter.string(from: date)
        } else {
            let formatter = DateFormatter()
            formatter.dateStyle = .long   // "June 10, 2026"
            formatter.timeStyle = .none
            return formatter.string(from: date)
        }
    }

    // "2:30 PM"
    static func timeString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    // "2:30" or "12:05" (for audio duration in mm:ss format)
    static func durationString(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }

    // Groups entries by their calendar day (start of day).
    // Returns sorted array of (date, entries) tuples, newest day first.
    static func groupByDay(_ entries: [JournalEntry]) -> [(date: Date, entries: [JournalEntry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.createdAt)
        }
        return grouped
            .sorted { $0.key > $1.key } // newest day first
            .map { (date: $0.key, entries: $0.value.sorted { $0.createdAt > $1.createdAt }) }
    }

    // MARK: - Private

    private static func isDateInLastWeek(_ date: Date) -> Bool {
        let calendar = Calendar.current
        guard let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date()) else { return false }
        return date > weekAgo
    }
}
