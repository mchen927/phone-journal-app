import AppIntents

// AppShortcutsProvider pre-registers phrases with Siri so users don't
// have to manually create a shortcut. These phrases are available
// immediately after the app is installed.
struct PhoneJournalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RecordJournalIntent(),
            phrases: [
                // \(.applicationName) is replaced with your app's display name.
                // Siri recognizes any of these phrases.
                "Journal a thought with \(.applicationName)",
                "Record a journal entry with \(.applicationName)",
                "New journal entry in \(.applicationName)",
                "Capture a thought with \(.applicationName)",
                "Start journaling with \(.applicationName)",
            ],
            shortTitle: "Journal a Thought",
            systemImageName: "mic.fill"
        )
    }
}
