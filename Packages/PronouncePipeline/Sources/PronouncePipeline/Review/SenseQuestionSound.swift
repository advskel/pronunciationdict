/// One sound of a word as the review is asked about it (REQ-REV-2).
internal struct SenseQuestionSound: Codable, Hashable, Sendable {
    /// The IPA.
    internal let ipa: String

    /// The language of an original-language sound; nil for American English.
    internal let lang: String?

    /// The codes of its parts of speech and verb forms, as its sources give them.
    internal let tags: [String]

    /// Its usages, as its sources give them.
    internal let usages: [String]

    /// The sound as an answer keeps it.
    internal var asKept: SenseSound { SenseSound(ipa: ipa, lang: lang) }

    /// The sound as a line names it: its IPA, then what its sources say of it in parentheses.
    internal var shown: String {
        let given = [tags, usages].filter { !$0.isEmpty }.map { $0.joined(separator: ", ") }
        let said = lang.map { "original, \($0)" } ?? given.joined(separator: ": ")
        return said.isEmpty ? ipa : "\(ipa) (\(said))"
    }
}
