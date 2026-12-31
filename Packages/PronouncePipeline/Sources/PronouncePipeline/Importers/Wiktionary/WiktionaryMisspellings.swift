import Foundation
import PronounceKit

/// Gathers the spellings that Wiktionary has only as a misspelling of another word (REQ-MRG-17).
///
/// Wiktionary has a page for a common misspelling, often with a pronunciation: *rendevous*. One
/// that is also a word of its own, such as *calender*, is none.
internal struct WiktionaryMisspellings {
    /// What a line with the tag of a misspelling holds.
    private static let marker = Array(#""misspelling""#.utf8)

    /// The headwords with an entry whose every sense is a misspelling, each with the word that the
    /// first one stands for, or no text.
    private var wrong: [ExactText: String] = [:]

    /// The headwords with an entry that has any other sense.
    private var right: Set<ExactText> = []

    /// The spellings that every entry has only as a misspelling, each with the word it stands for.
    ///
    /// One with capitals counts in small letters too, as a source without capitals writes it
    /// (*phillipines*), unless a word has those letters: *Juice* is a slip for Jews and *XBox* one
    /// for Xbox, but *juice* and *xbox* are none.
    internal var spellings: [ExactText: String] {
        var found = wrong.filter { !right.contains($0.key) }
        var small: [ExactText: String] = [:]
        for (spelling, word) in found {
            let text = ExactText(spelling.text.lowercased())
            if found[text] == nil {
                small[text] = word
            }
        }
        for word in right {
            small[ExactText(word.text.lowercased())] = nil
        }
        found.merge(small) { own, _ in own }
        return found
    }

    /// Whether a spelling has the letters of the word it stands for, without its accents: that is
    /// no slip (*communiques*).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - word: The word.
    /// - Returns: True when only accents tell them apart.
    private static func lacksAccentsOnly(_ spelling: String, of word: String) -> Bool {
        spelling != word && SpellingKeys.compared(word, with: spelling) == spelling
    }

    /// Reads one English entry.
    ///
    /// - Parameters:
    ///   - word: Its headword.
    ///   - line: Its line.
    ///   - decoder: Decodes the line, when it has the tag.
    internal mutating func read(_ word: String, line: Data, decoder: JSONDecoder) {
        guard line.containsBytes(Self.marker),
            let entry = try? decoder.decode(WiktionaryEntry.self, from: line),
            entry.isOnlyMisspelling, !Self.lacksAccentsOnly(entry.word, of: entry.meant ?? "")
        else {
            right.insert(ExactText(word))
            return
        }
        let spelling = ExactText(entry.word)
        if wrong[spelling, default: ""].isEmpty {
            wrong[spelling] = entry.meant ?? ""
        }
    }
}
