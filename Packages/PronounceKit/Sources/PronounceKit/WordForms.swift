/// The entries the lookup builds from entries the dictionary has: an inflection of a known word,
/// a compound of two known words, and a name of known words (`07` §3).
///
/// Pronunciations are joined by phonemes, never by strings, so no two phonemes run together by
/// accident (REQ-IPA-4), and the result is normalized (REQ-IPA-8).
public enum WordForms {
    /// P-CONF-5: what a pronunciation made from others keeps of the lowest one's confidence, for
    /// the merge too, which cuts words out of longer names (REQ-MRG-12).
    public static var compositionConfidence: Double { KitConstants.compositionConfidence }

    /// An inflection of a base entry (REQ-WF-3): spelled as typed, of the base's kind, with the
    /// detail "from *base*", and up to P-WF-3 of the base's `en-US` pronunciations, each
    /// extended by the ending's sound.
    ///
    /// - Parameters:
    ///   - spelling: The query as typed, without spaces at its ends.
    ///   - base: The base's entry, a plain one (REQ-ENT-9).
    ///   - ending: The ending taken off.
    /// - Returns: The entry, or nil when no pronunciation could be extended.
    public static func inflection(spelling: String, base: Entry, ending: InflectionEnding)
        -> Entry?
    {
        guard base.isPlain else {
            return nil
        }
        let carried = base.pronunciations.filter(\.language.isAmericanEnglish)
            .prefix(KitConstants.carriedPronunciations)
        var pronunciations: [Pronunciation] = []
        for pronunciation in carried {
            guard let extended = inflected(pronunciation, ending: ending),
                !pronunciations.contains(where: { $0.ipa == extended.ipa })
            else {
                continue
            }
            pronunciations.append(extended)
        }
        return try? Entry(
            spelling: spelling,
            kind: base.kind,
            pronunciations: pronunciations,
            // REQ-WF-3: a fictional name's form keeps its series.
            context: base.context,
            detail: KitConstants.builtDetailStart + base.spelling
        )
    }

    /// One base pronunciation with an ending's sound added (REQ-WF-2): labeled `derived`, with
    /// the base's note, sources, and references and the confidence of P-CONF-4 (D-248), in the
    /// base's form (D-243).
    ///
    /// - Parameters:
    ///   - base: An `en-US` pronunciation.
    ///   - ending: The ending.
    /// - Returns: The pronunciation, or nil when it cannot be made.
    public static func inflected(_ base: Pronunciation, ending: InflectionEnding)
        -> Pronunciation?
    {
        guard base.language.isAmericanEnglish, var words = try? IPAReader.words(of: base.ipa),
            let lastPhoneme = words.last.flatMap(Self.lastPhoneme)
        else {
            return nil
        }
        let sound = ending.sound(after: lastPhoneme)
        // D-242: an unmarked base of one syllable is stressed, and keeps it once the ending
        // adds a syllable.
        if words.count == 1, isUnmarkedOneSyllable(words[0]), sound.contains(where: isVowel) {
            words[0].insert(.stress(.primary), at: 0)
        }
        words[words.count - 1] += sound
        return built(
            words,
            from: [base],
            confidence: base.confidence * KitConstants.inflectionConfidence,
            note: base.note
        )
    }

    /// A compound of two plain entries (REQ-WF-4, REQ-WF-6): one word made of the first `en-US`
    /// pronunciation of each part, the first part keeping its primary stress or taking it on
    /// its one syllable and the second part's primary stress or one syllable made secondary
    /// (D-242), a `word` spelled as typed (D-248).
    ///
    /// - Parameters:
    ///   - spelling: The query as typed, without spaces at its ends.
    ///   - first: The first part's entry.
    ///   - second: The second part's entry.
    /// - Returns: The entry, or nil when a part has no pronunciation of one word.
    public static func compound(spelling: String, first: Entry, second: Entry) -> Entry? {
        guard let head = firstAmerican(of: first), let tail = firstAmerican(of: second),
            let headWords = try? IPAReader.words(of: head.ipa), headWords.count == 1,
            let tailWords = try? IPAReader.words(of: tail.ipa), tailWords.count == 1
        else {
            return nil
        }
        var start = headWords[0]
        if isUnmarkedOneSyllable(start) {
            start.insert(.stress(.primary), at: 0)
        }
        var end = tailWords[0].map { token -> IPAToken in
            token == .stress(.primary) ? .stress(.secondary) : token
        }
        if isUnmarkedOneSyllable(end) {
            end.insert(.stress(.secondary), at: 0)
        }
        let parts = [head, tail]
        guard
            let pronunciation = built(
                [start + end],
                from: parts,
                confidence: lowestConfidence(of: parts) * KitConstants.compositionConfidence,
                note: nil
            )
        else {
            return nil
        }
        return try? Entry(
            spelling: spelling,
            kind: .word,
            pronunciations: [pronunciation],
            detail: detail(naming: [first, second])
        )
    }

    /// A name made of known words (REQ-WF-5, REQ-WF-6): each word's first `en-US`
    /// pronunciation, joined by spaces, each word of one syllable with the primary stress
    /// (D-242); a `name` when any part is a `name`, else a `word`, spelled as typed (D-248).
    ///
    /// - Parameters:
    ///   - spelling: The query as typed, without spaces at its ends.
    ///   - parts: Each word's entry, in order.
    /// - Returns: The entry, or nil when a part has no pronunciation or there are fewer than
    ///   two.
    public static func name(spelling: String, parts: [Entry]) -> Entry? {
        let firsts = parts.compactMap(firstAmerican)
        guard parts.count > 1, firsts.count == parts.count else {
            return nil
        }
        var words: [[IPAToken]] = []
        for pronunciation in firsts {
            guard let tokens = try? IPAReader.words(of: pronunciation.ipa) else {
                return nil
            }
            words += tokens.map { word in
                isUnmarkedOneSyllable(word) ? [.stress(.primary)] + word : word
            }
        }
        guard
            let pronunciation = built(
                words,
                from: firsts,
                confidence: lowestConfidence(of: firsts) * KitConstants.compositionConfidence,
                note: nil
            )
        else {
            return nil
        }
        return try? Entry(
            spelling: spelling,
            kind: parts.contains { $0.kind == .name } ? .name : .word,
            pronunciations: [pronunciation],
            detail: detail(naming: parts)
        )
    }

    /// What a built entry was built from, as its detail names it (REQ-UI-15, D-248): the base's
    /// spelling, or the parts' spellings.
    ///
    /// - Parameter entry: An entry.
    /// - Returns: The spellings; none when the entry is not one the lookup built.
    public static func builtFrom(_ entry: Entry) -> [String] {
        guard let detail = entry.detail, detail.hasPrefix(KitConstants.builtDetailStart),
            entry.pronunciations.allSatisfy({ $0.label == .derived })
        else {
            return []
        }
        return detail.dropFirst(KitConstants.builtDetailStart.count)
            .components(separatedBy: KitConstants.builtDetailJoin)
    }

    /// A `derived` pronunciation built from others: their sources, each once, with their
    /// references (D-248), kept vowels when any of them keeps them (D-243).
    ///
    /// - Parameters:
    ///   - words: The tokens of each word.
    ///   - parts: The pronunciations it is built from.
    ///   - confidence: Its confidence.
    ///   - note: Its note, if any.
    /// - Returns: The pronunciation, or nil when it is not valid.
    private static func built(
        _ words: [[IPAToken]], from parts: [Pronunciation], confidence: Double, note: String?
    ) -> Pronunciation? {
        let keepsVowels = parts.contains(where: \.keepsVowelsBeforeR)
        guard
            let american = try? AmericanIPA(
                tokens: words, form: keepsVowels ? .keepingVowelsBeforeR : .generalAmerican)
        else {
            return nil
        }
        var sources: [SourceCode] = []
        for source in parts.flatMap(\.sources) where !sources.contains(source) {
            sources.append(source)
        }
        return try? Pronunciation(
            ipa: american.text,
            language: .americanEnglish,
            label: .derived,
            sources: sources,
            confidence: confidence,
            note: note,
            reviewed: false,
            references: Array(Set(parts.flatMap(\.references))),
            builtFromKeptVowels: keepsVowels
        )
    }

    /// The detail of a composed entry: "from *part* + *part*", in the parts' spellings (D-248).
    ///
    /// - Parameter parts: The parts' entries.
    /// - Returns: The detail.
    private static func detail(naming parts: [Entry]) -> String {
        KitConstants.builtDetailStart
            + parts.map(\.spelling).joined(separator: KitConstants.builtDetailJoin)
    }

    /// An entry's first `en-US` pronunciation.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The pronunciation, if it has one.
    private static func firstAmerican(of entry: Entry) -> Pronunciation? {
        entry.pronunciations.first(where: \.language.isAmericanEnglish)
    }

    /// The lowest confidence of some pronunciations.
    ///
    /// - Parameter pronunciations: The pronunciations, not empty.
    /// - Returns: The lowest confidence.
    private static func lowestConfidence(of pronunciations: [Pronunciation]) -> Double {
        pronunciations.map(\.confidence).min() ?? 0
    }

    /// The last phoneme of a word.
    ///
    /// - Parameter word: The word's tokens.
    /// - Returns: The phoneme, if the word has one.
    private static func lastPhoneme(of word: [IPAToken]) -> String? {
        for token in word.reversed() {
            if case .phoneme(let symbol) = token {
                return symbol
            }
        }
        return nil
    }

    /// Whether a token is a vowel.
    ///
    /// - Parameter token: The token.
    /// - Returns: True for a vowel phoneme.
    private static func isVowel(_ token: IPAToken) -> Bool {
        if case .phoneme(let symbol) = token {
            return IPASymbols.isVowel(symbol)
        }
        return false
    }

    /// Whether a word has one syllable and no stress mark, which REQ-IPA-5 leaves unmarked
    /// though it is stressed (D-242).
    ///
    /// - Parameter word: The word's tokens.
    /// - Returns: True for such a word.
    private static func isUnmarkedOneSyllable(_ word: [IPAToken]) -> Bool {
        let hasMark = word.contains { token in
            if case .stress = token { true } else { false }
        }
        return !hasMark && word.filter(isVowel).count == 1
    }
}
