/// A pronunciation in American English IPA, in the one stored form (`03` §2).
///
/// The only way to make one is to normalize (REQ-IPA-8), so every value is valid, and only a
/// valid pronunciation reaches the respelling (REQ-RSP-6). Two values with the same text are
/// the same value.
public struct AmericanIPA: Sendable, Hashable, CustomStringConvertible {
    /// The pronunciation as stored and shown.
    public let text: String

    /// The syllables of each word, which the respelling builds on.
    ///
    /// They hold what the text says and no more: the only syllable of a one-word pronunciation
    /// is unstressed, as the text writes it without a mark (REQ-IPA-5).
    internal let words: [[Syllable]]

    /// The pronunciation as stored and shown.
    public var description: String { text }

    /// The phonemes of each word, in order, without stress marks: what a reader of the
    /// pronunciation hears first, for the importers' REQ-IMP-4. `syllableCounts` gives how many
    /// syllables each word has.
    public var phonemesByWord: [[String]] {
        words.map { $0.flatMap(\.phonemes) }
    }

    /// The number of syllables of each word (REQ-SYL-1), for REQ-IMP-4.
    public var syllableCounts: [Int] {
        words.map(\.count)
    }

    /// Whether the pronunciation is one word of one syllable, which is written without a stress
    /// mark (REQ-IPA-5) and respelled in capitals (D-18).
    internal var isOneSyllable: Bool { words.count == 1 && words[0].count == 1 }

    /// Normalizes a string (REQ-IPA-8): stress marks moved to syllable starts, table 2.1 and the
    /// rules for dots and one-syllable words applied, extra spaces dropped (D-79).
    ///
    /// - Parameters:
    ///   - text: A string of the symbols of REQ-IPA-1, with stress marks, dots, and spaces.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (A-4, REQ-IPA-10).
    /// - Throws: `IPAError` when the string cannot be put into the form.
    public init(_ text: String, form: IPAForm = .generalAmerican) throws(IPAError) {
        try self.init(tokens: IPAReader.words(of: text), form: form)
    }

    /// Normalizes a pronunciation that a reader has already split into phonemes and stress
    /// marks, one list for each word, so that no two phonemes are joined by accident.
    ///
    /// - Parameters:
    ///   - tokens: The tokens of each word.
    ///   - form: Whether the rows of table 2.1 that merge sounds apply (A-4, REQ-IPA-10).
    /// - Throws: `IPAError` when the pronunciation cannot be put into the form.
    public init(tokens: [[IPAToken]], form: IPAForm = .generalAmerican) throws(IPAError) {
        // A word of no tokens is what a lone dot leaves, and is dropped (D-152).
        let nonEmpty = tokens.filter { !$0.isEmpty }
        guard let first = nonEmpty.first else {
            throw .empty
        }
        var syllablesByWord: [[Syllable]] = []
        for word in nonEmpty {
            let segments = try Self.segments(of: word)
            syllablesByWord.append(
                Syllabifier.syllables(of: CanonicalSequences.apply(to: segments, form: form)))
        }
        let hasMark = first.contains { token in
            if case .stress = token { true } else { false }
        }
        if nonEmpty.count == 1, !hasMark {
            Self.stressDiphthongBeforeRColoredSchwa(&syllablesByWord[0])
        }
        // A pronunciation of two or more syllables has a primary stress (D-78).
        let syllables = syllablesByWord.joined()
        if syllables.count > 1, !syllables.contains(where: { $0.stress == .primary }) {
            throw .noPrimaryStress
        }
        // A one-word, one-syllable pronunciation has no stress mark (REQ-IPA-5), so its syllable
        // keeps none either, whatever mark its source gave.
        if syllablesByWord.count == 1, syllablesByWord[0].count == 1 {
            syllablesByWord[0][0].stress = .unstressed
        }
        self.words = syllablesByWord
        self.text = Self.write(syllablesByWord)
    }

    /// Whether a phoneme is a vowel, for REQ-IMP-4: a vowel of REQ-IPA-1, or ɜ, the input-only
    /// vowel that table 2.1 rewrites (D-152).
    ///
    /// - Parameter phoneme: The phoneme.
    /// - Returns: True for a vowel.
    public static func isVowel(_ phoneme: String) -> Bool {
        IPASymbols.isVowel(phoneme)
    }

    /// Whether a string is valid: normalizing it changes nothing (REQ-IPA-8).
    ///
    /// - Parameters:
    ///   - text: The string.
    ///   - form: The form it must be valid in (A-4, REQ-IPA-10).
    /// - Returns: True when the string is already in the stored form.
    public static func isValid(_ text: String, form: IPAForm = .generalAmerican) -> Bool {
        (try? Self(text, form: form))?.text == text
    }

    /// Whether two pronunciations are the same value: their stored texts are equal (REQ-IPA-8).
    ///
    /// - Parameters:
    ///   - lhs: One pronunciation.
    ///   - rhs: Another pronunciation.
    /// - Returns: True when both have the same text.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.text == rhs.text
    }

    /// Gives an unmarked aɪ, aʊ, or ɔɪ followed by ɚ the primary stress, when they are the
    /// word's only vowels: *fire* /faɪɹ/ is ˈfaɪɚ, *hour* /aʊɚ/ is ˈaʊɚ (REQ-IPA-8, D-152).
    ///
    /// - Parameter syllables: The syllables of a one-word pronunciation with no stress mark.
    private static func stressDiphthongBeforeRColoredSchwa(_ syllables: inout [Syllable]) {
        guard let first = syllables.first, first.nucleus.count == 1,
            let diphthong = first.nucleus.first,
            CanonicalSequences.diphthongsBeforeR.contains(diphthong),
            syllables.dropFirst().map(\.nucleus) == [[IPASymbols.rColoredSchwa]]
        else {
            return
        }
        syllables[0].stress = .primary
    }

    /// Gives each stress mark to the next vowel of its word, remembers the phoneme it stands
    /// before (REQ-SYL-3, D-492), and checks the phonemes.
    ///
    /// - Parameter tokens: One word's tokens.
    /// - Returns: The word's phonemes, each vowel with its stress.
    /// - Throws: `IPAError` for an unknown phoneme, a mark with no vowel after it, two marks
    ///   before one vowel (D-79), or a word with no vowel (REQ-IPA-6).
    private static func segments(of tokens: [IPAToken]) throws(IPAError) -> [IPASegment] {
        var segments: [IPASegment] = []
        var pending: Stress?
        var followsMark = false
        for token in tokens {
            switch token {
            case .stress(let stress):
                guard pending == nil else {
                    throw .twoMarksBeforeOneVowel
                }
                pending = stress
                followsMark = true

            case .phoneme(let symbol):
                var segment = IPASegment(symbol: symbol)
                segment.isMarked = followsMark
                followsMark = false
                if segment.isVowel {
                    segment.stress = pending ?? .unstressed
                    pending = nil
                } else if !IPASymbols.consonants.contains(symbol) {
                    throw .unknownSymbol(symbol)
                }
                segments.append(segment)
            }
        }
        guard pending == nil else {
            throw .markWithoutVowel
        }
        guard segments.contains(where: \.isVowel) else {
            throw .wordWithoutVowel
        }
        return segments
    }

    /// Writes syllables in the stored form: a mark at the start of each stressed syllable
    /// (REQ-IPA-2), and a dot between two phonemes that would otherwise read as one
    /// (REQ-IPA-4).
    ///
    /// - Parameter words: The syllables of each word.
    /// - Returns: The text.
    private static func write(_ words: [[Syllable]]) -> String {
        words.map { syllables in
            var written = ""
            var previous: String?
            for syllable in syllables {
                if let mark = Self.mark(for: syllable.stress) {
                    written.append(mark)
                    previous = nil
                }
                for phoneme in syllable.phonemes {
                    if let previous, IPASymbols.twoLetterPhonemes.contains(previous + phoneme) {
                        written.append(IPASymbols.dot)
                    }
                    written += phoneme
                    previous = phoneme
                }
            }
            return written
        }
        .joined(separator: String(IPASymbols.space))
    }

    /// The mark written for a stress.
    ///
    /// - Parameter stress: A syllable's stress.
    /// - Returns: The mark, or nil for an unstressed syllable.
    private static func mark(for stress: Stress) -> Character? {
        switch stress {
        case .unstressed:
            nil

        case .primary:
            IPASymbols.primaryMark

        case .secondary:
            IPASymbols.secondaryMark
        }
    }

    /// Hashes the stored text, which is all that equality compares.
    ///
    /// - Parameter hasher: The hasher to feed.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(text)
    }

    /// Whether this pronunciation counts as the same as another (REQ-MRG-2, REQ-FB-6, D-27, D-84,
    /// D-112, D-215): the same phonemes across word spaces, every ɪ without primary stress read
    /// as ə, and the primary stresses of one among those of the other.
    ///
    /// The test is not transitive; the merge groups one entry's forms with
    /// `SameSoundKey.keys(of:)`, which is.
    ///
    /// - Parameter other: Another pronunciation.
    /// - Returns: True when the two count as the same.
    public func isSameSound(as other: Self) -> Bool {
        SameSoundKey(self).isSame(as: SameSoundKey(other))
    }
}
