import Foundation

// Rule-based text cleanup pipeline.
// Runs on ALL iOS versions (no AI needed).
// Removes filler words, stutters, and cleans punctuation.
struct TextProcessor {

    // MARK: - Filler Word Patterns

    // Each tuple: (regex pattern, replacement string).
    // \b = word boundary -- ensures we match whole words, not parts of words.
    // Example: \bum\b matches "um" but NOT "umbrella" or "aluminum".
    private static let fillerPatterns: [(String, String)] = [
        (#"\b[Uu]mm?\b"#, ""),
        (#"\b[Uu]hh?\b"#, ""),
        (#"\b[Hh]mm+\b"#, ""),
        (#"\b[Aa]hh?\b"#, ""),
        (#"\b[Ee]rr?\b"#, ""),
        (#"\byou know\b"#, ""),
        (#"\bI mean\b"#, ""),
        (#"\bbasically\b"#, ""),
        (#"\bso yeah\b"#, ""),
        (#"\byeah so\b"#, ""),
        (#"\band stuff\b"#, ""),
        (#"\bor whatever\b"#, ""),
        (#"\bkind of like\b"#, ""),
        (#"\bjust like\b"#, ""),
        // "like" as filler: only remove when followed by a pronoun/article.
        // "like I think" → filler. "I like pizza" → NOT filler.
        (#"\blike\b(?=\s+(?:I|we|he|she|they|it|the|a|my|your|this|that))"#, ""),
    ]

    // MARK: - Public API

    static func cleanTranscription(_ text: String) -> String {
        var result = text
        result = removeFillers(from: result)
        result = removeStutters(from: result)
        result = cleanWhitespace(result)
        result = ensureTrailingPunctuation(result)
        return result
    }

    // MARK: - Step 1: Remove Filler Words

    static func removeFillers(from text: String) -> String {
        var result = text
        for (pattern, replacement) in fillerPatterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                continue
            }
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: replacement)
        }
        return result
    }

    // MARK: - Step 2: Remove Stutters/Repeated Words

    // "I I think" → "I think", "the the project" → "the project"
    static func removeStutters(from text: String) -> String {
        var result = text
        // Regex: capture a word (\w+), then match the same word repeated after whitespace (\1).
        // $1 replaces both occurrences with just the first one.
        if let regex = try? NSRegularExpression(pattern: #"\b(\w+)\s+\1\b"#, options: [.caseInsensitive]) {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "$1")
        }
        return result
    }

    // MARK: - Step 3: Clean Up Whitespace

    static func cleanWhitespace(_ text: String) -> String {
        var result = text
        // Collapse multiple spaces into one
        if let regex = try? NSRegularExpression(pattern: #"\s{2,}"#) {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: " ")
        }
        // Remove space before punctuation
        if let regex = try? NSRegularExpression(pattern: #"\s+([.,!?;:])"#) {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "$1")
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Step 4: Ensure Trailing Punctuation

    static func ensureTrailingPunctuation(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return trimmed }
        let lastChar = trimmed.last!
        if !".!?".contains(lastChar) {
            return trimmed + "."
        }
        return trimmed
    }
}
