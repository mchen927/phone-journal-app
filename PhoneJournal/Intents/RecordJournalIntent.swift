import AppIntents

// This struct defines a Siri Shortcut. When the user says
// "Hey Siri, journal a thought", iOS matches it to this intent
// and calls perform().
struct RecordJournalIntent: AppIntent {

    // The human-readable name shown in the Shortcuts app.
    static var title: LocalizedStringResource = "Record a Journal Entry"

    // Description shown below the title in the Shortcuts app.
    static var description: IntentDescription =
        IntentDescription("Start recording a new voice journal entry in ThoughtDrop.")

    // This tells iOS to launch and foreground the app when the intent runs.
    // Without this, the intent would execute in the background (no UI).
    static var openAppWhenRun: Bool = true

    // The code that runs when Siri triggers this intent.
    @MainActor
    func perform() async throws -> some IntentResult {
        // Post an internal notification that ContentView listens for.
        // ContentView receives this and presents RecordingView.
        NotificationCenter.default.post(name: .startRecording, object: nil)
        return .result()
    }
}
