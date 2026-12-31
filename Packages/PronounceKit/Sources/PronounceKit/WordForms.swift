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
    /// detail "from *base*", and up to P-WF-3 of the base's `en-US` pronunciations, or all of its
    /// main ones when they are more (REQ-WF-11), each extended by the ending's sound.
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
        let main = mainSounds(of: base).count
        let carried = base.pronunciations.filter(\.language.isAmericanEnglish)
            .prefix(max(main, KitConstants.carriedPronunciations))
        var pronunciations: [Pronunciation] = []
        for pronunciation in carried {
            let isMain = main > 1 && pronunciation.label.isMain
            guard let extended = inflected(pronunciation, ending: ending, isMain: isMain),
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
        inflected(base, ending: ending, isMain: false)
    }

    /// One base pronunciation with an ending's sound added; see `inflected(_:ending:)`.
    ///
    /// - Parameters:
    ///   - base: An `en-US` pronunciation.
    ///   - ending: The ending.
    ///   - isMain: Whether it is one of several main sounds of the base (REQ-WF-11).
    /// - Returns: The pronunciation, or nil when it cannot be made.
    private static func inflected(
        _ base: Pronunciation, ending: InflectionEnding, isMain: Bool
    ) -> Pronunciation? {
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
            note: base.note,
            isMain: isMain
        )
    }

    /// A compound of two plain entries (REQ-WF-4, REQ-WF-6): one word made of the first `en-US`
    /// pronunciation of each part, or of each of a part's main ones (REQ-WF-11), a `word` spelled
    /// as typed (D-248).
    ///
    /// - Parameters:
    ///   - spelling: The query as typed, without spaces at its ends.
    ///   - first: The first part's entry.
    ///   - second: The second part's entry.
    /// - Returns: The entry, or nil when a part has no pronunciation of one word.
    public static func compound(spelling: String, first: Entry, second: Entry) -> Entry? {
        let ways = combinations(of: [first, second].map(mainSounds(of:)))
        let pronunciations = ways.compactMap { sounds in
            joinedAsOne(sounds, isMain: ways.count > 1)
        }
        guard !pronunciations.isEmpty else {
            return nil
        }
        return try? Entry(
            spelling: spelling,
            kind: .word,
            pronunciations: distinct(pronunciations),
            detail: detail(naming: [first.spelling, second.spelling])
        )
    }

    /// The sound of a compound: the first part keeps its primary stress or takes it on its one
    /// syllable, and the second part's primary stress or one syllable is made secondary (D-242).
    ///
    /// - Parameters:
    ///   - parts: The sounds of its two parts.
    ///   - isMain: Whether it is one of several main sounds.
    /// - Returns: The pronunciation, or nil when a part is not of one word.
    private static func joinedAsOne(_ parts: [Pronunciation], isMain: Bool) -> Pronunciation? {
        guard let head = parts.first, let tail = parts.last,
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
        return built(
            [start + end],
            from: parts,
            confidence: lowestConfidence(of: parts) * KitConstants.compositionConfidence,
            note: nil,
            isMain: isMain
        )
    }

    /// The sounds of an entry that a built one takes: its main ones when it has several
    /// (REQ-WF-11), else its first `en-US` one.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The sounds; none when it has no `en-US` one.
    internal static func mainSounds(of entry: Entry) -> [Pronunciation] {
        let american = entry.pronunciations.filter(\.language.isAmericanEnglish)
        let main = american.filter(\.label.isMain)
        return main.count > 1 ? main : Array(american.prefix(1))
    }

    /// Every way in which the sounds of some parts go together, one of each; only their first ones
    /// when the ways are more than P-WF-8.
    ///
    /// - Parameter parts: The sounds of each part.
    /// - Returns: The ways, in order; none when a part has no sound.
    internal static func combinations(of parts: [[Pronunciation]]) -> [[Pronunciation]] {
        let count = parts.map(\.count).reduce(1, *)
        let taken =
            count > KitConstants.mostCombinedPronunciations
            ? parts.map { Array($0.prefix(1)) } : parts
        var ways: [[Pronunciation]] = [[]]
        for sounds in taken {
            ways = ways.flatMap { way in sounds.map { way + [$0] } }
        }
        return ways
    }

    /// Pronunciations without those whose text an earlier one has.
    ///
    /// - Parameter pronunciations: The pronunciations.
    /// - Returns: The first of each text.
    internal static func distinct(_ pronunciations: [Pronunciation]) -> [Pronunciation] {
        var kept: [Pronunciation] = []
        for pronunciation in pronunciations
        where !kept.contains(where: { $0.ipa == pronunciation.ipa }) {
            kept.append(pronunciation)
        }
        return kept
    }

    /// What a built entry was built from, as its detail names it (REQ-UI-15, D-248): the base's
    /// spelling, or the parts' spellings.
    ///
    /// - Parameter entry: An entry.
    /// - Returns: The spellings; none when the entry is not one the lookup built.
    public static func builtFrom(_ entry: Entry) -> [String] {
        guard let detail = entry.detail, detail.hasPrefix(KitConstants.builtDetailStart),
            entry.pronunciations.allSatisfy(\.label.isDerived)
        else {
            return []
        }
        return detail.dropFirst(KitConstants.builtDetailStart.count)
            .components(separatedBy: KitConstants.builtDetailJoin)
    }

    /// A `derived` pronunciation built from others: their sources, each once, with their
    /// references (D-248), kept vowels when any of them keeps them (D-243), and reviewed only when
    /// all of them are, since it is no better than an AI's answer in it (D-535).
    ///
    /// - Parameters:
    ///   - words: The tokens of each word.
    ///   - parts: The pronunciations it is built from.
    ///   - confidence: Its confidence.
    ///   - note: Its note, if any.
    ///   - isMain: Whether it is one of several main sounds (REQ-WF-11).
    /// - Returns: The pronunciation, or nil when it is not valid.
    internal static func built(
        _ words: [[IPAToken]],
        from parts: [Pronunciation],
        confidence: Double,
        note: String?,
        isMain: Bool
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
            label: isMain ? .derivedMain : .derived,
            sources: sources,
            confidence: confidence,
            note: note,
            reviewed: parts.allSatisfy(\.reviewed),
            references: Array(Set(parts.flatMap(\.references))),
            builtFromKeptVowels: keepsVowels
        )
    }

    /// The detail of a composed entry: "from *part* + *part*", in the parts' spellings (D-248).
    ///
    /// - Parameter parts: The parts' spellings.
    /// - Returns: The detail.
    internal static func detail(naming parts: [String]) -> String {
        KitConstants.builtDetailStart + parts.joined(separator: KitConstants.builtDetailJoin)
    }

    /// An entry's first `en-US` pronunciation.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The pronunciation, if it has one.
    internal static func firstAmerican(of entry: Entry) -> Pronunciation? {
        entry.pronunciations.first(where: \.language.isAmericanEnglish)
    }

    /// The lowest confidence of some pronunciations.
    ///
    /// - Parameter pronunciations: The pronunciations, not empty.
    /// - Returns: The lowest confidence.
    internal static func lowestConfidence(of pronunciations: [Pronunciation]) -> Double {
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
    internal static func isUnmarkedOneSyllable(_ word: [IPAToken]) -> Bool {
        let hasMark = word.contains { token in
            if case .stress = token { true } else { false }
        }
        return !hasMark && word.filter(isVowel).count == 1
    }
}
