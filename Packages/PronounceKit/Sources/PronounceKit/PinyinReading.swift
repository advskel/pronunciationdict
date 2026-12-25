/// A name in pinyin read as Mandarin syllables, and how an American says it (REQ-CONV-7, D-485,
/// D-486, D-488).
public struct PinyinReading: Sendable, Hashable {
    /// The vowel of an open syllable that is weak before others: *de*, *he*, *zi*.
    private static let openVowel = "ʌ"

    /// The sounds in the opening of such a syllable with which it keeps its vowel inside a name.
    private static let keepingOpenVowel: Set<String> = ["z", "w", "j"]

    /// The letters with which a syllable inside a word begins only after an apostrophe:
    /// *Xi'an*, but *xian*.
    private static let lettersAfterApostrophe: Set<Character> = ["a", "e", "o"]

    /// What no other spelling begins a syllable with (REQ-CONV-7, D-488).
    private static let clearOpenings = ["zh", "xi", "xu", "qi"]

    /// Sounds that count as one when a reading is compared with a known sound: the weak vowels as
    /// the full ones, and the glides as their vowels, so that ˈdʒiaʊ for *jiao* is no *ji'ao*.
    private static let alike = ["ə": "ʌ", "ɚ": "ɝ", "j": "i", "w": "u"]

    /// The syllables of each word, by their letters in small.
    public let words: [[String]]

    /// The sound: the last syllable of each word has the primary stress and the others the
    /// secondary, but an open uh before others is weak.
    public var sound: AmericanIPA? {
        try? AmericanIPA(tokens: words.map(Self.tokens))
    }

    /// How many syllables inside the words begin with a letter that wants an apostrophe.
    private let unmarkedVowels: Int

    /// How many syllables it has.
    private var count: Int { words.joined().count }

    /// Makes a reading.
    ///
    /// - Parameters:
    ///   - words: The syllables of each word.
    ///   - unmarkedVowels: How many of them lack the apostrophe they should have.
    private init(words: [[String]], unmarkedVowels: Int) {
        self.words = words
        self.unmarkedVowels = unmarkedVowels
    }

    /// Reads the spelling of a name; nil when it is not pinyin or cannot have as many syllables.
    ///
    /// Several spellings can be cut in two ways: *Changen* is Chang'en or Chan'gen. The one with
    /// as many syllables as the name has characters is read, or else with the fewest; of several,
    /// the one nearest the sound that someone who knew the characters gave; then the one that
    /// lacks no apostrophe.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - characters: How many Chinese characters write the name, or nil when that is not known.
    ///   - known: A sound given by someone who knew them, or nil.
    public init?(_ spelling: String, characters: Int? = nil, near known: AmericanIPA? = nil) {
        let target = known.map { Self.compared($0.phonemesByWord.joined()) }
        let ranked = Self.readings(of: spelling)
            .filter { characters == nil || $0.count == characters }
            .map { reading in
                let own = Self.compared(
                    reading.sound.map { Array($0.phonemesByWord.joined()) } ?? [])
                let edits = target.map { PronunciationScore.edits(between: own, and: $0) } ?? 0
                return (rank: [reading.count, edits, reading.unmarkedVowels], reading: reading)
            }
        // Of equals the first, so that the choice does not change from run to run.
        guard
            let best = ranked.enumerated().min(by: { first, second in
                (first.element.rank + [first.offset])
                    .lexicographicallyPrecedes(second.element.rank + [second.offset])
            })
        else {
            return nil
        }
        self = best.element.reading
    }

    /// Reads a word that the dictionary lacks and that is clearly pinyin (D-488).
    ///
    /// It is nothing but
    /// whole syllables, at most P-PIN-1 of them, none that wants an apostrophe, and one that
    /// begins with zh, xi, xu, or qi, as those of no other language do. Nil for any other word:
    /// *Shaquan* has none of the four.
    ///
    /// - Parameter word: The word as typed.
    public init?(clearly word: String) {
        let clear = Self.readings(of: word).filter { reading in
            reading.words.count == 1 && reading.unmarkedVowels == 0
                && reading.count <= KitConstants.longestUnknownPinyin
                && reading.words.joined().contains { syllable in
                    Self.clearOpenings.contains(where: syllable.hasPrefix)
                }
        }
        guard let shortest = clear.min(by: { $0.count < $1.count }) else {
            return nil
        }
        self = shortest
    }

    /// The entry of a word that the dictionary lacks and that is clearly pinyin: a `name` whose
    /// sound the table gives, labeled `guess`, since about one such word in ten is not Chinese
    /// (REQ-WF-7, D-488).
    ///
    /// - Parameter word: The word as typed.
    /// - Returns: The entry, or nil when the word is not clearly pinyin.
    public static func guess(of word: String) -> Entry? {
        guard let reading = Self(clearly: word)?.sound,
            let pronunciation = try? Pronunciation(
                ipa: reading.text,
                language: .americanEnglish,
                label: .guess,
                sources: [.pinyin],
                confidence: KitConstants.pinyinConfidence,
                reviewed: false
            )
        else {
            return nil
        }
        return try? Entry(spelling: word, kind: .name, pronunciations: [pronunciation])
    }

    /// Every way to read a spelling as pinyin.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The readings, at most P-PIN-2 syllables to a word; none when it is not pinyin.
    private static func readings(of spelling: String) -> [Self] {
        var readings = [Self(words: [], unmarkedVowels: 0)]
        for word in spelling.split(whereSeparator: \.isWhitespace) {
            let pieces = word.split { SpellingKeys.isApostrophe($0) || SpellingKeys.isHyphen($0) }
            var cuts: [[[String]]] = [[]]
            for piece in pieces {
                let letters = Array(SpellingKeys.searchKey(String(piece)))
                let own = syllables(of: letters, limit: KitConstants.longestPinyin)
                cuts = cuts.flatMap { before in own.map { before + [$0] } }
            }
            readings = readings.flatMap { reading in
                cuts.map { cut in
                    let missing = cut.flatMap { $0.dropFirst() }
                        .count { $0.first.map(lettersAfterApostrophe.contains) == true }
                    return Self(
                        words: reading.words + [Array(cut.joined())],
                        unmarkedVowels: reading.unmarkedVowels + missing)
                }
            }
        }
        return readings.filter { !$0.words.isEmpty && $0.words.allSatisfy { !$0.isEmpty } }
    }

    /// Every way to cut letters into whole syllables, the longest first syllable first.
    ///
    /// - Parameters:
    ///   - letters: The letters, in small.
    ///   - limit: The most syllables.
    /// - Returns: The ways; none when there is none, one empty way for no letters.
    private static func syllables(of letters: [Character], limit: Int) -> [[String]] {
        guard !letters.isEmpty else {
            return [[]]
        }
        guard limit > 0 else {
            return []
        }
        let longest = min(PinyinTable.longestSyllable, letters.count)
        return stride(from: longest, to: 0, by: -1).flatMap { length -> [[String]] in
            let first = String(letters.prefix(length))
            guard PinyinTable.sounds[first] != nil else {
                return []
            }
            return syllables(of: Array(letters.dropFirst(length)), limit: limit - 1)
                .map { [first] + $0 }
        }
    }

    /// The tokens of one word.
    ///
    /// - Parameter word: Its syllables.
    /// - Returns: The tokens, each mark before its syllable; normalizing takes it from a name of
    ///   one syllable (REQ-IPA-5).
    private static func tokens(of word: [String]) -> [IPAToken] {
        let said = word.flatMap { PinyinTable.sounds[$0] ?? [] }
        return said.enumerated().flatMap { place, sounds -> [IPAToken] in
            let isWeak =
                sounds.last == openVowel
                && (place == 0
                    || !sounds.contains(where: keepingOpenVowel.contains)
                        && !sounds.starts(with: ["t", "s"]))
            if place == said.count - 1 {
                return [.stress(.primary)] + sounds.map(IPAToken.phoneme)
            }
            if isWeak {
                return (sounds.dropLast() + [IPASymbols.schwa]).map(IPAToken.phoneme)
            }
            return [.stress(.secondary)] + sounds.map(IPAToken.phoneme)
        }
    }

    /// The sounds as a reading is compared with a known sound.
    ///
    /// - Parameter phonemes: The phonemes.
    /// - Returns: The phonemes.
    private static func compared(_ phonemes: some Sequence<String>) -> [String] {
        phonemes.map { alike[$0] ?? $0 }
    }
}
