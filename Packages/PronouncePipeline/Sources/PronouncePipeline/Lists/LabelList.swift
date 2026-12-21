import Foundation
import PronounceKit

/// The labels that `gaps` reads from a Wikidata query of D-389, the food and drink, the fiction
/// and myth, or the people's names: each label cleaned, one for each search key, the highest
/// count first.
internal struct LabelList: Equatable {
    /// One label of the list.
    internal struct Label: Equatable {
        /// The label, cleaned by `cleanedLabel(_:droppingEndings:)`.
        internal let name: String

        /// The count that ranks it (`WikidataRows.Row.count`).
        internal let count: Int
    }

    /// The labels, one for each search key, the highest count first; of two with the same
    /// count, in code-point order (REQ-PIPE-2).
    internal let labels: [Label]

    /// Reads a query's answer (D-389).
    ///
    /// - Parameters:
    ///   - data: The answer's bytes, JSON.
    ///   - file: The answer's path, for errors.
    ///   - endings: The words, in small letters, a label loses at its end.
    /// - Returns: The list.
    /// - Throws: `PipelineError.unreadableFile` when the answer is not the query's JSON.
    internal static func read(_ data: Data, file: String, droppingEndings endings: Set<String>)
        throws(PipelineError) -> Self
    {
        var best: [String: Label] = [:]
        for row in try WikidataRows.read(data, file: file).rows {
            guard let name = cleanedLabel(row.label, droppingEndings: endings) else {
                continue
            }
            // D-389: one label for each search key, the one with the highest count.
            let label = Label(name: name, count: row.count)
            let key = SpellingKeys.searchKey(name)
            if let kept = best[key], !precedes(label, kept) {
                continue
            }
            best[key] = label
        }
        return Self(labels: best.values.sorted(by: precedes))
    }

    /// A label as `gaps` lists it, or nil when it is left out (D-389).
    ///
    /// A last word among `endings` is dropped ("Talisker distillery" is *Talisker*). A label is
    /// left out when it does not begin with a letter; holds a digit, a letter that does not fold
    /// to a to z (*Αλέξανδρος*), or a mark other than D-389's; has a word of two or more
    /// capitals only (*Chianti DOCG*); or has more than D-389's words.
    ///
    /// - Parameters:
    ///   - label: Wikidata's English label.
    ///   - endings: The words, in small letters, a label loses at its end.
    /// - Returns: The label, or nil.
    internal static func cleanedLabel(_ label: String, droppingEndings endings: Set<String>)
        -> String?
    {
        var words = label.split(separator: " ").map(String.init)
        if words.count > 1, let last = words.last, endings.contains(last.lowercased()) {
            words.removeLast()
        }
        guard let first = words.first?.first, first.isLetter,
            words.count <= PipelineConstants.labelMostWords,
            words.allSatisfy({ word in
                word.count < PipelineConstants.labelCapitalsFewest
                    || !word.allSatisfy(\.isUppercase)
            }),
            words.joined().allSatisfy({ character in
                PipelineConstants.labelMarks.contains(character) || foldsToPlainLetters(character)
            })
        else {
            return nil
        }
        return words.joined(separator: " ")
    }

    /// Whether a character is a letter that folds to one or more of a to z, as *é* to e or *æ*
    /// to ae.
    ///
    /// - Parameter character: The character.
    /// - Returns: True for such a letter.
    private static func foldsToPlainLetters(_ character: Character) -> Bool {
        let folded = SpellingKeys.searchKey(String(character))
        return character.isLetter && !folded.isEmpty
            && folded.unicodeScalars.allSatisfy { ("a"..."z").contains($0) }
    }

    /// Whether one label comes before another: a higher count first, then the name in
    /// code-point order.
    ///
    /// - Parameters:
    ///   - first: One label.
    ///   - second: The other.
    /// - Returns: True when `first` comes first.
    private static func precedes(_ first: Label, _ second: Label) -> Bool {
        first.count != second.count
            ? first.count > second.count
            : first.name.unicodeScalars.lexicographicallyPrecedes(second.name.unicodeScalars)
    }
}
