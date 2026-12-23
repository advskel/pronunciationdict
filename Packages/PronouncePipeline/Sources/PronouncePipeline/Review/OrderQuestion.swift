import PronounceKit

/// What a line of the review tells of a spelling (REQ-REV-5, REQ-REV-7): its American sounds, each
/// with a letter, and its meanings, each with a number, shuffled so that nothing tells which is
/// first today.
internal struct OrderQuestion: Codable, Hashable, Sendable {
    /// The letters that name the sounds.
    private static let letters = Array("abcdefghijklmnopqrstuvwxyz")

    /// The spelling: of several, the one with the fewest capitals.
    internal let spelling: String

    /// The fingerprint of its entries.
    internal let fingerprint: String

    /// The popularity of its search key (P-SRCH-7).
    internal let popularity: Int

    /// The sounds, in the line's order.
    internal let sounds: [String]

    /// The meanings, in the line's order, at most P-REV-7.
    internal var meanings: [ReviewMeaning]

    /// How many more meanings the app shows.
    internal let more: Int

    /// What Wiktionary defines, for a word split by its senses; empty for any other.
    internal let definitions: String

    /// Asks about a spelling.
    ///
    /// - Parameters:
    ///   - group: Its entries.
    ///   - cards: What the app shows of them.
    ///   - popularity: The popularity of its key.
    ///   - definitions: The definitions of the split words.
    internal init(
        about group: ReviewGroup, cards: ReviewCards, popularity: Int, definitions: WordDefinitions
    ) {
        var seed = ChunkSeed(text: group.key)
        let listed = cards.shown.prefix(PipelineConstants.reviewMeanings)
        let soundPlaces = Set(listed.flatMap { cards.soundsOf[$0] }).sorted()
            .shuffled(using: &seed)
        let headline = Self.headline(of: listed.map { group.entries[$0].spelling })
        let named = NameCapitals.capitalized(headline)
        meanings = listed.shuffled(using: &seed).map { index in
            let entry = group.entries[index]
            let isTold = entry.spelling == headline || entry.spelling == named
            return ReviewMeaning(
                place: group.places[index],
                kind: entry.kind.code,
                spelling: isTold ? "" : entry.spelling,
                sense: entry.sense.map(\.code),
                context: entry.context,
                detail: entry.detail,
                isDetailFromAI: entry.isDetailFromAI,
                sounds: cards.soundsOf[index].compactMap(soundPlaces.firstIndex(of:)).sorted()
            )
        }
        spelling = headline
        fingerprint = group.fingerprint
        self.popularity = popularity
        sounds = soundPlaces.map { cards.sounds[$0] }
        more = cards.shown.count - listed.count
        let split = listed.map { group.entries[$0] }.first { !$0.sense.isEmpty }
        self.definitions = split.map { definitions.text(for: $0.spelling) } ?? ""
    }

    /// The one spelling a line gives: the one with the fewest capitals, then the first in
    /// code-point order, whichever is first today.
    ///
    /// - Parameter spellings: The meanings' spellings, at least one.
    /// - Returns: The spelling.
    private static func headline(of spellings: [String]) -> String {
        spellings.min { first, second in
            let capitals = [first, second].map { $0.filter(\.isUppercase).count }
            return capitals[0] == capitals[1]
                ? first.precedesInCodePoints(second) : capitals[0] < capitals[1]
        } ?? ""
    }

    /// The letter of a sound: a to z, then aa, ab, and on.
    ///
    /// - Parameter place: The sound's place, from 0.
    /// - Returns: The letter.
    internal static func letter(_ place: Int) -> String {
        let last = String(letters[place % letters.count])
        return place < letters.count ? last : letter(place / letters.count - 1) + last
    }

    /// The place of the sound a letter names.
    ///
    /// - Parameter letter: The letter.
    /// - Returns: The place, or nil when no sound of the line has it.
    internal func sound(named letter: String) -> Int? {
        sounds.indices.first { Self.letter($0) == letter }
    }

    /// The meaning of a place in the group's own order.
    ///
    /// - Parameter place: The place, from 1.
    /// - Returns: The meaning, or nil when the line does not list it.
    internal func meaning(at place: Int) -> ReviewMeaning? {
        meanings.first { $0.place == place }
    }

    /// The number a line gives a meaning.
    ///
    /// - Parameter place: Its place in the group's own order.
    /// - Returns: The number, from 1; 0 when the line does not list it.
    internal func number(of place: Int) -> Int {
        (meanings.firstIndex { $0.place == place } ?? -1) + 1
    }

    /// The sounds and the meanings in words, as the lines of `order` and `looks` give them.
    ///
    /// - Parameter separator: What stands between the parts.
    /// - Returns: The text.
    internal func text(separator: String) -> String {
        let said = sounds.enumerated().map { "\(Self.letter($0)) /\($1)/" }
        let listed = meanings.enumerated().map { number, meaning in
            let own = meaning.sounds.map(Self.letter).joined(separator: ", ")
            return "\(number + 1) \(meaning.text(isMarked: true)) (\(own))"
        }
        let rest = more > 0 ? ["and \(more) more"] : []
        let defined = definitions.isEmpty ? [] : ["defined as \(definitions)"]
        return (["sounds: " + said.joined(separator: ", ")] + listed + rest + defined)
            .joined(separator: separator)
    }
}
