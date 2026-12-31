import PronounceKit

/// One card of a result: a sound of a spelling, everything it names, and how it is said
/// (REQ-UI-9, REQ-UI-10, D-396).
public struct EntryCard: Sendable, Hashable {
    /// How many of the other American English sounds show before "N more" (P-UI-2).
    public static var otherSoundsShown: Int { FlowConstants.otherSoundsShown }

    /// The card's place in the result, from 0.
    public let position: Int

    /// The spelling shown: that of the first entry, which is of the spelling's main kind.
    public let spelling: String

    /// What the card names: one line for each kind, in the order of the entries (REQ-UI-10).
    public let names: [KindMeanings]

    /// The pronunciations, in display order (REQ-UI-11).
    public let pronunciations: [CardPronunciation]

    /// For an entry the lookup built, the spellings it was built from, which the card names as
    /// "from *base*" or "from *part* + *part*" (REQ-UI-15, D-248); empty otherwise.
    public let builtFrom: [String]

    /// The entries the card shows, in `sort` order, each with only the pronunciations on it.
    ///
    /// A favorite keeps a copy of them, which makes the same card again (REQ-USR-2).
    public let entries: [Entry]

    /// The spelling and sound a star on the card follows (D-397); nil for a card without an
    /// American English pronunciation.
    internal let sound: CardSound?

    /// The card's own sound, which stands first and large (REQ-UI-11).
    public var ownPronunciation: CardPronunciation? { pronunciations.first }

    /// The sounds that stand first and large: the card's own, and for a word that Americans say in
    /// several ways about as often, each of them (REQ-UI-34, D-541).
    public var mainSounds: [CardPronunciation] {
        pronunciations.prefix(1) + pronunciations.dropFirst().filter(\.label.isMain)
    }

    /// The other American English sounds, under "Also said" (REQ-UI-11).
    public var otherSounds: [CardPronunciation] {
        pronunciations.dropFirst().filter { sound in
            sound.language.isAmericanEnglish && !sound.label.isMain
        }
    }

    /// The original-language pronunciations after the card's own, which always show (REQ-PROD-4).
    public var originals: [CardPronunciation] {
        pronunciations.dropFirst().filter { !$0.language.isAmericanEnglish }
    }

    /// Whether the card has a Sources button (REQ-UI-14): not one that the dictionary says nothing
    /// of, whose every sound is a guess, since no source gave it (D-529).
    public var hasSources: Bool { pronunciations.contains { $0.label != .guess } }

    /// Whether the card has a sound besides its main ones, which "Also said" heads (REQ-UI-11): a
    /// native line without one, "Slovak name", stands without the heading (D-473).
    public var saysMore: Bool { (otherSounds + originals).contains { !$0.ipa.isEmpty } }

    /// The one meaning of a card that names one thing; nil for a card with more, and for a word's
    /// uses (REQ-UI-10).
    public var onlyMeaning: CardMeaning? {
        guard names.count == 1, let line = names.first, line.uses.isEmpty, line.count == 1 else {
            return nil
        }
        return line.meanings.first
    }

    /// Makes a card.
    ///
    /// - Parameters:
    ///   - position: The card's place in the result.
    ///   - spelling: The spelling.
    ///   - names: What the card names, by kind.
    ///   - pronunciations: The pronunciations.
    ///   - builtFrom: What a built entry was built from; empty for others.
    ///   - entries: The entries the card shows, each with only the pronunciations on it.
    public init(
        position: Int,
        spelling: String,
        names: [KindMeanings],
        pronunciations: [CardPronunciation],
        builtFrom: [String] = [],
        entries: [Entry] = []
    ) {
        self.position = position
        self.spelling = spelling
        self.names = names
        self.pronunciations = pronunciations
        self.builtFrom = builtFrom
        self.entries = entries
        self.sound = CardSound(entries: entries)
    }
}
