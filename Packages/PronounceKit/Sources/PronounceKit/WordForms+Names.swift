// swift-format takes no access level on an extension.

/// The name or phrase the lookup builds from its words (`07` §3).
extension WordForms {  // swiftlint:disable:this extension_access_modifier
    /// A name made of known words (REQ-WF-5 to REQ-WF-9): each word's sound, joined by spaces,
    /// each word of one syllable but a little one with the primary stress (D-242, D-491); a `name`
    /// when any part is one, else a `word`, spelled as typed (D-248).
    ///
    /// - Parameters:
    ///   - spelling: The query as typed, without spaces at its ends.
    ///   - parts: Its words, in order.
    /// - Returns: The entry, or nil when a part has no American pronunciation, there are fewer
    ///   than two, or none but numerals.
    public static func name(spelling: String, parts: [NamePart]) -> Entry? {
        let sounds = parts.compactMap(\.sound)
        guard parts.count > 1, let first = sounds.first,
            sounds.count == parts.count(where: { !$0.isNumeral })
        else {
            return nil
        }
        var words: [[IPAToken]] = []
        for part in parts {
            guard let own = part.words else {
                return nil
            }
            words += own
        }
        let lowest = sounds.map(\.confidence).min() ?? first.confidence
        guard
            let pronunciation = built(
                words,
                from: sounds,
                confidence: lowest * KitConstants.compositionConfidence,
                note: nil
            )
        else {
            return nil
        }
        return try? Entry(
            spelling: spelling,
            kind: parts.contains(where: \.isName) ? .name : .word,
            pronunciations: [pronunciation],
            detail: detail(naming: parts.map(\.spelling))
        )
    }
}
