import PronounceKit

/// The entries of one spelling as the review names them for good (REQ-REV-5): in an order of
/// their own, which today's order does not change, with a fingerprint.
internal struct ReviewGroup: Sendable {
    /// What stands between the parts of the text the fingerprint is made of.
    private static let partSeparator = "\u{1F}"

    /// What stands between the entries in that text.
    private static let entrySeparator = "\u{1E}"

    /// The tags of a verb's past form.
    private static let pastTags: Set<PronunciationTag> = [.past, .pastParticiple]

    /// The search key of the spelling.
    internal let key: String

    /// The entries, in `sort` order.
    internal let entries: [Entry]

    /// The place of each entry in the group's own order, from 1: an accepted answer names a
    /// meaning by it.
    internal let places: [Int]

    /// The hash of the key and of the entries' kinds, spellings, contexts, senses, and sounds, but
    /// not of their details, except where nothing else tells two entries apart (REQ-REV-5).
    internal let fingerprint: String

    /// Whether a use of a split word has no words that tell it from the others (REQ-REV-13).
    internal var hasUntoldUse: Bool { Self.hasUntoldUse(among: entries) }

    /// Reads a group.
    ///
    /// - Parameters:
    ///   - key: The search key of the entries' spellings.
    ///   - entries: The entries, in `sort` order.
    internal init(key: String, entries: [Entry]) {
        self.key = key
        self.entries = entries
        var texts = entries.map(Self.text)
        let counts = Dictionary(texts.map { ($0, 1) }, uniquingKeysWith: +)
        for index in texts.indices where counts[texts[index], default: 0] > 1 {
            // D-458: two things of one kind, said the same.
            texts[index] += Self.partSeparator + (entries[index].detail ?? "")
        }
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

    /// Whether a use of a split word has no words that tell it from the others (REQ-REV-13).
    ///
    /// A verb's past form needs none, unless another use is one too: both cards of *skied* would
    /// say "verb, past tense".
    ///
    /// - Parameter entries: The word's entries.
    /// - Returns: True when one has none.
    internal static func hasUntoldUse(among entries: [Entry]) -> Bool {
        let uses = entries.filter { !$0.sense.isEmpty }
        return uses.count > 1
            && uses.contains { use in
                use.detail == nil
                    && (!isPastForm(use.sense) || uses.count { $0.sense == use.sense } > 1)
            }
    }

    /// Whether a sense is a verb's past form and nothing else, which its name tells enough of.
    ///
    /// - Parameter sense: The sense.
    /// - Returns: True for "verb, past tense", false for "verb, past tense, adjective".
    private static func isPastForm(_ sense: [PronunciationTag]) -> Bool {
        sense.contains(where: pastTags.contains)
            && sense.allSatisfy { $0 == .verb || pastTags.contains($0) }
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
