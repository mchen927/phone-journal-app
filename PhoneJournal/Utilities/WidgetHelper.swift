import WidgetKit
import Foundation

// Updates the shared data that the widget reads.
// Called from the main app whenever a journal entry is created or deleted.
//
// Widgets run in a separate process and can't access SwiftData directly.
// We bridge data through App Group UserDefaults -- a shared key-value store
// that both the main app and widget extension can read/write.
enum WidgetHelper {

    private static let suiteName = "group.com.thoughtdrop.phonejournal"

    static func updateWidgetData(
        lastEntryPreview: String?,
        lastEntryTime: Date?,
        currentStreak: Int
    ) {
        let defaults = UserDefaults(suiteName: suiteName)
        defaults?.set(lastEntryPreview, forKey: "lastEntryPreview")
        defaults?.set(lastEntryTime, forKey: "lastEntryTime")
        defaults?.set(currentStreak, forKey: "currentStreak")

        // Tell iOS to refresh all our widgets with new data.
        WidgetCenter.shared.reloadAllTimelines()
    }
}
