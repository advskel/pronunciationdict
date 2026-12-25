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

    /// The pronunciation it takes, if its entry has one; none for a numeral.
    internal var sound: Pronunciation? {
        switch self {
        case .chinese(let entry):
            entry.pinyinPronunciation

        case .little(let entry), .word(let entry):
            WordForms.firstAmerican(of: entry)

        case .numeral:
            nil
        }
    }

    /// The tokens of each of its words with their stress, or nil when it has no sound.
    internal var words: [[IPAToken]]? {  // swiftlint:disable:this discouraged_optional_collection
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
