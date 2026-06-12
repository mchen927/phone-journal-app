import SwiftUI

struct ContentView: View {
    @State private var showRecording = false

    var body: some View {
        NavigationStack {
            JournalListView()
                .fullScreenCover(isPresented: $showRecording) {
                    RecordingView(isPresented: $showRecording)
                }
        }
        // Listen for the "start recording" notification from Siri/Widget/deep link.
        // When received, present the recording screen as a full-screen modal.
        .onReceive(NotificationCenter.default.publisher(for: .startRecording)) { _ in
            showRecording = true
        }
        // Handle deep link URLs (from widget taps): phonejournal://record
        .onOpenURL { url in
            if url.host == "record" {
                showRecording = true
            }
        }
    }
}

extension Notification.Name {
    static let startRecording = Notification.Name("startRecording")
}

#Preview {
    ContentView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
