import Foundation
import SwiftData

// @Model tells SwiftData: "persist this class to the database."
// Every property becomes a column in the underlying SQLite table.
// SwiftData auto-generates the schema -- no manual SQL needed.
@Model
class JournalEntry {
    // Unique identifier for this entry.
    // UUID generates a 128-bit random ID like "550e8400-e29b-41d4-a716-446655440000".
    var id: UUID

    // When the recording started -- auto-captured, user never types this.
    var createdAt: Date

    // The raw, untouched transcription from Apple Speech.
    var rawTranscription: String

    // The cleaned transcription after filler/stutter removal.
    var cleanedTranscription: String

    // The file name of the .m4a audio file stored in Documents/audio/.
    // We store just the name (not full path) because iOS can change paths between launches.
    var audioFileName: String

    // Recording length in seconds. TimeInterval is a type alias for Double.
    var duration: TimeInterval

    // Whether transcription has completed. Lets the UI show "Transcribing..." placeholder.
    var isTranscribed: Bool

    // User-selected mood emoji (optional -- user can skip).
    var mood: String?

    init(
        audioFileName: String,
        duration: TimeInterval = 0
    ) {
        self.id = UUID()
        self.createdAt = Date()
        self.rawTranscription = ""
        self.cleanedTranscription = ""
        self.audioFileName = audioFileName
        self.duration = duration
        self.isTranscribed = false
        self.mood = nil
    }
}
