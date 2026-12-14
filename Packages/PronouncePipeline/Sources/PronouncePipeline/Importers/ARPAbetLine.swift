/// One line of a CMUdict-format file, as CMUdict and AmEPD write them (`05` §3): a headword, an
/// optional suffix in parentheses, the phonemes, and an optional comment after `#`.
internal struct ARPAbetLine: Equatable {
    /// The headword without its suffix.
    internal let headword: String

    /// The text inside the headword's trailing parentheses: a variant number such as `2`, or a
    /// tag such as `noun`; nil when there is none.
    internal let suffix: String?

    /// The phonemes, separated by spaces.
    internal let phonemes: String

    /// The text after `#`, trimmed; nil when there is none.
    internal let comment: String?

    /// Whether the suffix only numbers a variant, such as `(2)`.
    internal var isVariantNumber: Bool {
        suffix.map { !$0.isEmpty && $0.allSatisfy(\.isNumber) } ?? false
    }

    /// Splits a line; it fails when the line has no headword or no phonemes.
    ///
    /// - Parameter line: The line.
    internal init?(_ line: String) {
        let parts = line.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)
        let body = parts[0].trimmingSpaces
        let note = parts.count > 1 ? parts[1].trimmingSpaces : ""
        guard let space = body.firstIndex(of: " ") else {
            return nil
        }
        var word = String(body[..<space])
        let sounds = body[space...].trimmingSpaces
        guard !word.isEmpty, !sounds.isEmpty else {
            return nil
        }
        var inside: String?
        if word.hasSuffix(")"), let open = word.lastIndex(of: "("), open > word.startIndex {
            inside = String(word[word.index(after: open)..<word.index(before: word.endIndex)])
            word = String(word[..<open])
        }
        headword = word
        suffix = inside
        phonemes = sounds
        comment = note.isEmpty ? nil : note
    }
}
