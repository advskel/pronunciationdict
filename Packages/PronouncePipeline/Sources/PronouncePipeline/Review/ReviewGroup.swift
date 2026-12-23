import PronounceKit

/// The entries of one spelling as the review names them for good (REQ-REV-5): in an order of
/// their own, which today's order does not change, with a fingerprint.
internal struct ReviewGroup: Sendable {
    /// What stands between the parts of the text the fingerprint is made of.
    private static let partSeparator = "\u{1F}"

    /// What stands between the entries in that text.
    private static let entrySeparator = "\u{1E}"

    /// The search key of the spelling.
    internal let key: String

    /// The entries, in `sort` order.
    internal let entries: [Entry]

    /// The place of each entry in the group's own order, from 1: an accepted answer names a
    /// meaning by it.
    internal let places: [Int]

    /// The hash of the key and of the entries' kinds, spellings, contexts, senses, and sounds, but
    /// not of their details (REQ-REV-5).
    internal let fingerprint: String

    /// Reads a group.
    ///
    /// - Parameters:
    ///   - key: The search key of the entries' spellings.
    ///   - entries: The entries, in `sort` order.
    internal init(key: String, entries: [Entry]) {
        self.key = key
        self.entries = entries
        let texts = entries.map(Self.text)
        let ordered = entries.indices.sorted { first, second in
            texts[first] == texts[second]
                ? first < second : texts[first].precedesInCodePoints(texts[second])
        }
        var own = Array(repeating: 0, count: entries.count)
        for (place, index) in ordered.enumerated() {
            own[index] = place + 1
        }
        places = own
        let whole = ([key] + ordered.map { texts[$0] }).joined(separator: Self.entrySeparator)
        fingerprint = ChunkSeed.digits(of: whole, count: PipelineConstants.fingerprintDigits)
    }

    /// What the fingerprint keeps of an entry, its sounds in no order of today's.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The text.
    private static func text(of entry: Entry) -> String {
        let sounds = entry.pronunciations.compactMap(\.americanIPA?.text)
        return
            ([
                entry.kind.code, entry.spelling, entry.context,
                entry.sense.map(\.code).joined(separator: ","),
            ] + sounds.sorted { $0.precedesInCodePoints($1) }).joined(separator: partSeparator)
    }
}
