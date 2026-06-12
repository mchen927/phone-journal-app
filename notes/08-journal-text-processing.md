# 08 - Journal Text Processing (Making Transcriptions Read Like a Journal)

## The Problem

When you transcribe spoken audio, you get raw speech. Raw speech is messy:

```
Raw transcription:
"um so like today I was thinking about um you know the project and uh 
I think we should like probably go with the second option because like 
you know it just makes more sense and um yeah that's basically it"
```

That doesn't read like a journal entry. It reads like someone talking (because it is). 
A journal should feel intentional, clean, and reflective.

---

## The Solution: A Text Processing Pipeline

We pass the raw transcription through a series of cleanup steps:

```
Raw transcription (from Apple Speech)
    ↓
Step 1: Remove filler words (um, uh, like, you know, basically)
    ↓
Step 2: Clean up repeated words and stutters ("I I think" → "I think")
    ↓
Step 3: Fix punctuation and sentence boundaries
    ↓
Step 4 (Premium): AI polish with Apple Foundation Models
    ↓
Clean journal entry
```

We ALWAYS keep the original raw transcription available. The user can toggle 
between "raw" and "cleaned" in the entry detail view. Never destroy the original.

---

## Step 1: Filler Word Removal (Simple, No AI Needed)

This is basic string processing. We define a list of filler words/phrases and strip them:

```swift
class TextProcessor {

    private static let fillerPatterns: [(pattern: String, replacement: String)] = [
        // Single filler words (with word boundaries so we don't match inside real words)
        (#"\bum\b"#, ""),
        (#"\buh\b"#, ""),
        (#"\bhmm\b"#, ""),
        (#"\bahh?\b"#, ""),
        (#"\berr?\b"#, ""),
        
        // Filler phrases
        (#"\byou know\b"#, ""),
        (#"\bI mean\b"#, ""),
        (#"\bbasically\b"#, ""),
        (#"\bactually\b"#, ""),       // only when used as filler, tricky
        (#"\blike\b(?=\s+(I|we|he|she|they|it|the|a|my|you))"#, ""),  // "like I think" but not "I like pizza"
        (#"\bso yeah\b"#, ""),
        (#"\byeah so\b"#, ""),
        (#"\bkind of\b"#, ""),
        (#"\bsort of\b"#, ""),
        (#"\bjust like\b"#, ""),
        (#"\band stuff\b"#, ""),
        (#"\bor whatever\b"#, ""),
        (#"\banyway(s)?\b"#, ""),
    ]

    static func removeFillers(from text: String) -> String {
        var result = text
        for (pattern, replacement) in fillerPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(result.startIndex..., in: result)
                result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: replacement)
            }
        }
        // Clean up extra whitespace left behind
        result = result.replacingOccurrences(of: #"\s{2,}"#, with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespaces)
    }
}
```

**How regex word boundaries work:**
- `\b` = a word boundary (the edge between a word character and a non-word character)
- `\bum\b` matches the word "um" but NOT "umbrella" or "aluminum"
- The `like` pattern is special: we only remove "like" when it's followed by a pronoun
  or article (filler usage), not when it's a verb ("I like pizza")

**Before and after:**

```
Before: "um so like today I was thinking about um you know the project"
After:  "so today I was thinking about the project"
```

---

## Step 2: Stutter and Repetition Cleanup

People often repeat words when speaking:

```swift
static func removeStutters(from text: String) -> String {
    // Remove repeated words: "I I think" → "I think", "the the project" → "the project"
    var result = text
    if let regex = try? NSRegularExpression(pattern: #"\b(\w+)\s+\1\b"#, options: [.caseInsensitive]) {
        let range = NSRange(result.startIndex..., in: result)
        result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "$1")
    }
    return result
}
```

The regex `\b(\w+)\s+\1\b` captures a word, then matches the same word repeated after whitespace. `$1` replaces both with just the first occurrence.

---

## Step 3: Punctuation and Sentence Cleanup

Apple Speech usually adds punctuation, but not perfectly. We can clean it up:

```swift
static func cleanPunctuation(from text: String) -> String {
    var result = text
    
    // Remove leading conjunctions at sentence start (artifacts of filler removal)
    result = result.replacingOccurrences(
        of: #"(?<=\.\s+)[Aa]nd\s+"#,
        with: "",
        options: .regularExpression
    )
    
    // Capitalize first letter after periods
    result = result.replacingOccurrences(
        of: #"(?<=\.\s)([a-z])"#,
        with: "",  // we'd use a custom function for proper capitalization
        options: .regularExpression
    )
    
    // Ensure the text ends with a period
    let trimmed = result.trimmingCharacters(in: .whitespacesAndNewlines)
    if !trimmed.isEmpty && !trimmed.hasSuffix(".") && !trimmed.hasSuffix("!") && !trimmed.hasSuffix("?") {
        result = trimmed + "."
    }
    
    return result
}
```

---

## Step 4 (Premium): AI Polish with Apple Foundation Models

This is the game-changer. Apple's Foundation Models framework (iOS 26) gives us a 
free, on-device, ~3B parameter LLM. We can use it to turn messy transcriptions into 
clean, journal-quality prose -- entirely on-device, entirely private.

```swift
import FoundationModels

class JournalPolisher {

    func polish(rawText: String) async throws -> String {
        let session = LanguageModelSession()           // 1
        
        let prompt = """
        You are a journal text cleaner. Take this raw voice transcription and 
        rewrite it as a clean, first-person journal entry. 
        
        Rules:
        - Keep the same meaning and sentiment
        - Remove filler words and verbal tics
        - Fix grammar and sentence structure  
        - Keep it in first person
        - Don't add information that wasn't in the original
        - Don't change the tone (casual stays casual, serious stays serious)
        - Keep it concise
        
        Raw transcription:
        \(rawText)
        
        Clean journal entry:
        """
        
        let response = try await session.respond(to: prompt)  // 2
        return response.content                                // 3
    }
}
```

1. `LanguageModelSession()` -- creates a session with Apple's on-device LLM.
   No API keys. No internet. No cost. Runs on the Neural Engine.

2. `session.respond(to:)` -- sends the prompt to the model and awaits a response.
   Takes 1-3 seconds on-device for this kind of task.

3. `response.content` -- the generated text.

**Before and after with AI polish:**

```
Raw: "um so like today I was thinking about um you know the project and 
uh I think we should like probably go with the second option because like 
you know it just makes more sense and um yeah that's basically it"

AI Polished: "I was thinking about the project today. I think we should go 
with the second option -- it just makes more sense."
```

The AI version is dramatically cleaner while keeping the exact same meaning.

### Structured Output with @Generable

We can even get structured data from the model using Apple's guided generation:

```swift
@Generable
struct JournalCleanup {
    @Guide(description: "The cleaned journal text")
    var cleanedText: String
    
    @Guide(description: "The overall mood of the entry: positive, negative, neutral, or mixed")
    var mood: String
    
    @Guide(description: "2-4 word summary of the main topic")
    var topicSummary: String
}

func polishStructured(rawText: String) async throws -> JournalCleanup {
    let session = LanguageModelSession()
    let response: JournalCleanup = try await session.respond(
        to: "Clean this voice transcription into a journal entry: \(rawText)",
        generating: JournalCleanup.self
    )
    return response
    // response.cleanedText = "I was thinking about the project..."
    // response.mood = "neutral"
    // response.topicSummary = "Project decision"
}
```

This gives us free mood detection and topic tagging alongside the cleanup.

---

## The Full Pipeline

```swift
class TextProcessor {
    
    private let journalPolisher = JournalPolisher()
    
    // Free tier: rule-based cleanup
    func basicCleanup(_ text: String) -> String {
        var result = text
        result = Self.removeFillers(from: result)
        result = Self.removeStutters(from: result)
        result = Self.cleanPunctuation(from: result)
        return result
    }
    
    // Premium tier: AI polish (requires iOS 26 + Apple Intelligence enabled)
    func aiPolish(_ text: String) async throws -> String {
        return try await journalPolisher.polish(rawText: text)
    }
}
```

**Freemium breakdown for text processing:**

| Feature | Free | Premium |
|---------|------|---------|
| Raw transcription | Yes | Yes |
| Filler word removal | Yes | Yes |
| Stutter cleanup | Yes | Yes |
| Punctuation fixes | Yes | Yes |
| AI journal polish | No | Yes (on-device, free API) |
| Mood detection | No | Yes |
| Topic tagging | No | Yes |
| Daily/weekly summaries | No | Yes |

Note: Apple Foundation Models are free to use (no API costs), but they require 
iOS 26 and a device with Apple Intelligence support. We gate it behind "premium" 
as a feature differentiator, not because of cost.

---

## Data Model Update

We'll add fields to JournalEntry to support this:

```swift
@Model
class JournalEntry {
    var id: UUID
    var createdAt: Date
    var rawTranscription: String      // original, untouched transcription
    var cleanedTranscription: String  // after filler removal + cleanup
    var polishedTranscription: String? // AI-polished version (premium, optional)
    var mood: String?                 // AI-detected mood (premium)
    var topicSummary: String?         // AI-generated topic (premium)
    var audioFileName: String
    var duration: TimeInterval
    var isTranscribed: Bool
}
```

The UI shows `cleanedTranscription` by default, with options to view raw or polished.

---

## Key Takeaways

1. We run a 3-step rule-based pipeline for free: filler removal, stutter cleanup, punctuation
2. Apple Foundation Models (iOS 26) gives us free on-device AI for journal polishing
3. We always preserve the raw transcription -- never destroy the original
4. AI polish + mood detection + topic tagging are premium features
5. The `@Generable` macro lets us get structured data (mood, topic) alongside cleaned text
6. All processing happens on-device -- no data leaves the phone
