import SwiftUI
import SwiftData

// @main marks this as the app's entry point -- iOS starts here.
// This is equivalent to main() in C or index.js in a Node app.
@main
struct PhoneJournalApp: App {

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // .modelContainer sets up the SwiftData database.
        // It creates a SQLite file on first launch and makes
        // the database available to every view via @Environment.
        .modelContainer(for: JournalEntry.self)
    }
}
