/// What a name built from its words takes for one of them (REQ-WF-5 to REQ-WF-9).
public enum NamePart: Sendable, Hashable {
    /// A Chinese name, said by the table of pinyin syllables (REQ-WF-7, D-488).
    case chinese(Entry)

    /// A little word, such as *of* or *von*, which takes no stress (REQ-WF-8, D-491).
    case little(Entry)

    /// A Roman numeral after a name, said as its rank (REQ-WF-9, D-491).
    case numeral(NameNumeral)

    /// Any other word, said by its entry's first American pronunciation.
    case word(Entry)

    /// What the built entry's detail calls the part (REQ-WF-6): its entry's spelling, or the
    /// rank.
    public var spelling: String {
        switch self {
        case .chinese(let entry), .little(let entry), .word(let entry):
            entry.spelling

        case .numeral(let numeral):
            numeral.text
        }
    }

    /// Whether the part makes the whole a `name` (REQ-WF-5).
    public var isName: Bool {
        switch self {
        case .chinese:
            true

        case .little, .numeral:
            false

        case .word(let entry):
            entry.kind == .name
        }
    }

    /// Whether it is a numeral, which has no source of its own.
    internal var isNumeral: Bool {
        if case .numeral = self {
            return true
        }
        return false
    }

    /// The pronunciations it takes: its entry's first, or each main one when it has several
    /// (REQ-WF-11); none for a numeral, or an entry without one.
    internal var sounds: [Pronunciation] {
        switch self {
        case .chinese(let entry):
            [entry.pinyinPronunciation].compactMap(\.self)

        case .little(let entry):
            [WordForms.firstAmerican(of: entry)].compactMap(\.self)

        case .word(let entry):
            WordForms.mainSounds(of: entry)

        case .numeral:
            []
        }
    }

    /// The tokens of each of its words with their stress.
    ///
    /// - Parameter sound: The one of its sounds that is said; nil for a numeral.
    /// - Returns: The tokens, or nil when there is no sound or it cannot be read.
    internal func words(saying sound: Pronunciation?)
        -> [[IPAToken]]?  // swiftlint:disable:this discouraged_optional_collection
    {
        if case .numeral(let numeral) = self {
            return try? IPAReader.words(of: numeral.sound)
        }
        guard let own = sound.flatMap({ try? IPAReader.words(of: $0.ipa) }) else {
            return nil
        }
        if case .little = self {
            // D-491: *ibn* and *della* lose their mark, and *of* has none.
            return own.map { word in word.filter { $0 != .stress(.primary) } }
        }
        return own.map { word in
            WordForms.isUnmarkedOneSyllable(word) ? [.stress(.primary)] + word : word
        }
    }
}
