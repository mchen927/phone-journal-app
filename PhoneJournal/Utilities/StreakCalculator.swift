import Foundation

enum StreakCalculator {

    // Returns the number of consecutive days (ending today or yesterday)
    // that have at least one journal entry.
    static func currentStreak(entries: [JournalEntry]) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        // Build a set of unique days that have entries
        var daysWithEntries = Set<Date>()
        for entry in entries {
            let day = calendar.startOfDay(for: entry.createdAt)
            daysWithEntries.insert(day)
        }

        // Start counting from today. If today has no entry, try yesterday
        // (the streak might still be alive if they haven't journaled today yet).
        var checkDate = today
        if !daysWithEntries.contains(today) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }
            checkDate = yesterday
        }

        var streak = 0
        while daysWithEntries.contains(checkDate) {
            streak += 1
            guard let previousDay = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = previousDay
        }

        return streak
    }

    // Returns the longest streak ever achieved.
    static func longestStreak(entries: [JournalEntry]) -> Int {
        guard !entries.isEmpty else { return 0 }

        let calendar = Calendar.current
        var daysWithEntries = Set<Date>()
        for entry in entries {
            daysWithEntries.insert(calendar.startOfDay(for: entry.createdAt))
        }

        let sortedDays = daysWithEntries.sorted()
        var longest = 1
        var current = 1

        for i in 1..<sortedDays.count {
            let daysBetween = calendar.dateComponents([.day], from: sortedDays[i - 1], to: sortedDays[i]).day ?? 0
            if daysBetween == 1 {
                current += 1
                longest = max(longest, current)
            } else {
                current = 1
            }
        }

        return longest
    }
}
