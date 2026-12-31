/// The name or phrase the lookup builds from its words (`07` §3).
extension WordForms {
    /// A name made of known words (REQ-WF-5 to REQ-WF-9): each word's sound, joined by spaces, or
    /// one name's sound for each way that its words' main sounds go together (REQ-WF-11),
    /// each word of one syllable but a little one with the primary stress (D-242, D-491); a `name`
    /// when any part is one, else a `word`, spelled as typed (D-248).
    ///
    /// - Parameters:
    ///   - spelling: The query as typed, without spaces at its ends.
    ///   - parts: Its words, in order.
    /// - Returns: The entry, or nil when a part has no American pronunciation, there are fewer
    ///   than two, or none but numerals.
    public static func name(spelling: String, parts: [NamePart]) -> Entry? {
        let sounds = parts.filter { !$0.isNumeral }.map(\.sounds)
        guard parts.count > 1, !sounds.isEmpty else {
            return nil
        }
        let ways = combinations(of: sounds)
        let pronunciations = ways.compactMap { way in
            joined(parts, saying: way, isMain: ways.count > 1)
        }
        guard !pronunciations.isEmpty else {
            return nil
        }
        return try? Entry(
            spelling: spelling,
            kind: parts.contains(where: \.isName) ? .name : .word,
            pronunciations: distinct(pronunciations),
            detail: detail(naming: parts.map(\.spelling))
        )
    }

    /// The sound of a name whose words are said in one way.
    ///
    /// - Parameters:
    ///   - parts: Its words.
    ///   - sounds: The sound of each that is no numeral, in order.
    ///   - isMain: Whether it is one of several main sounds.
    /// - Returns: The pronunciation, or nil when a sound cannot be read.
    private static func joined(_ parts: [NamePart], saying sounds: [Pronunciation], isMain: Bool)
        -> Pronunciation?
    {
        var left = sounds[...]
        var words: [[IPAToken]] = []
        for part in parts {
            guard let own = part.words(saying: part.isNumeral ? nil : left.popFirst()) else {
                return nil
            }
            words += own
        }
        return built(
            words,
            from: sounds,
            confidence: lowestConfidence(of: sounds) * KitConstants.compositionConfidence,
            note: nil,
            isMain: isMain
        )
    }
}
