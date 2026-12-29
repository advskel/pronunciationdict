import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of two sounds that both stay, the more usual one first (REQ-REV-15, D-509), and of a name
/// that Americans bear beside the sound nearest to its own language's (REQ-REV-17, D-514).
internal struct SoundPairTests {
    /// How the reviewers say *Erdos*.
    private static let theirs = "ˈɛɹdoʊʃ"

    /// How CMUdict says it.
    private static let ours = "ˈɝdoʊz"

    /// The American sounds of each entry, each with its sources.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The lines, such as "ˈɝdoʊz cmudict".
    private static func sounds(_ entries: [Entry]) -> [[String]] {
        entries.map { entry in
            entry.pronunciations.filter(\.language.isAmericanEnglish).map { sound in
                ([sound.ipa] + sound.sources.map(\.rawValue)).joined(separator: " ")
            }
        }
    }

    /// Two reviewers' answers applied: the first says `theirs`, the second finds some right.
    ///
    /// - Parameters:
    ///   - entry: The entry they were asked about.
    ///   - right: The sounds that the second finds right, the more usual first.
    /// - Returns: The sounds of the entry.
    private static func heard(_ entry: Entry, right: [String]) -> [String] {
        let question = SpellingReviewFixture.spelling([entry]).question
        var answer = SpellingAnswer(
            key: SpellingKeys.searchKey(entry.spelling), fingerprint: question.fingerprint)
        answer.ipa = theirs
        let outcome = SpellingReviewFixture.apply(
            [entry],
            answers: [answer],
            hearing: { _ in (right: right, own: nil) },
            third: .notAsked
        )
        return sounds(outcome.entries)[0]
    }

    /// Our sound of *Erdos* and another one.
    ///
    /// - Parameters:
    ///   - theirs: The other.
    ///   - isTheirsFirst: Whether it comes first.
    /// - Returns: The pair.
    private static func pair(_ theirs: String, isTheirsFirst: Bool) -> SoundPair {
        SoundPair(ours: ours, theirs: theirs, isTheirsFirst: isTheirsFirst, spelling: "Erdos")
    }

    /// An entry that says no more than its kind.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipa: The sound.
    ///   - source: Its source.
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func entry(
        _ spelling: String, _ kind: EntryKind, _ ipa: String, _ source: String
    ) throws -> Entry {
        try SpellingReviewFixture.entry(spelling, kind, [(ipa, [source])])
    }

    @Test
    internal func `REQ-REV-15 a sound that both reviewers put first comes before a guess (D-509)`()
        throws
    {
        let name = try Self.entry("Erdos", .name, Self.ours, "cmudict")
        #expect(
            Self.heard(name, right: [Self.theirs, Self.ours])
                == ["\(Self.theirs) generated", "\(Self.ours) cmudict"])
        // Ours first, or alone: as it was.
        for right in [[Self.ours, Self.theirs], [Self.ours]] {
            #expect(Self.heard(name, right: right) == ["\(Self.ours) cmudict"])
        }
        // Ours wrong: only theirs, as ever (REQ-REV-15).
        #expect(Self.heard(name, right: [Self.theirs]) == ["\(Self.theirs) generated"])
    }

    @Test(arguments: [
        (EntryKind.word, "cmudict", true), (.name, "generated", true), (.word, "generated", false),
        (.name, "wikipedia", false), (.name, "wiktionary", false),
    ])
    internal func `REQ-REV-15 only CMUdict's sound, or the AI's of a name, comes second (D-509)`(
        kind: EntryKind, source: String, isPair: Bool
    ) throws {
        // Far from ours, so that it is asked about whatever the source.
        let far = "ɡoʊnˈkælvɪks"
        let entry = try Self.entry("Erdos", kind, far, source)
        #expect(
            Self.heard(entry, right: [Self.theirs, far])
                == (isPair ? ["\(Self.theirs) generated"] : []) + ["\(far) \(source)"])
    }

    @Test
    internal func `REQ-REV-15 a pair goes to each entry with the same guess (D-509)`() throws {
        let pair = Self.pair(Self.theirs, isTheirsFirst: true)
        let name = try Self.entry("Erdos", .name, Self.ours, "cmudict")
        let word = try Self.entry("erdos", .word, Self.ours, "amepd")
        let other = try Self.entry("Erdos", .place, "ˈɛɹdəs", "wikipedia")
        #expect(
            Self.sounds(SoundPair.apply([pair], to: [name, word, other])) == [
                ["\(Self.theirs) generated", "\(Self.ours) cmudict"],
                ["\(Self.theirs) generated", "\(Self.ours) amepd"], ["ˈɛɹdəs wikipedia"],
            ])
        // A guide that says one bearer so: ours is no guess then, and stays alone.
        let person = try Self.entry("Erdos", .person, Self.ours, "sayhow")
        #expect(SoundPair.apply([pair], to: [name, person]) == [name, person])
        // The AI's own guess for a word is not touched for a name's sake.
        let guess = try Self.entry("erdos", .word, Self.ours, "generated")
        #expect(SoundPair.apply([pair], to: [name, guess]).last == guess)
    }

    @Test
    internal func `REQ-REV-15 a phrase is not said as the surname of its letters is (D-509)`()
        throws
    {
        let sound = "ˈjʌŋˌmæn"
        let pair = SoundPair(
            ours: sound, theirs: "ˈjʌŋmən", isTheirsFirst: true, spelling: "Youngman")
        let name = try Self.entry("Youngman", .name, sound, "cmudict")
        let phrase = try Self.entry("young man", .word, sound, "cmudict")
        let word = try Self.entry("youngman", .word, sound, "cmudict")
        let entries = SoundPair.apply([pair], to: [name, phrase, word])
        #expect(entries.map(\.pronunciations.count) == [2, 1, 2])
        // What was said of the phrase itself holds for it.
        let own = SoundPair(
            ours: sound, theirs: "ˈjʌŋˌmɛn", isTheirsFirst: true, spelling: "young man")
        #expect(
            SoundPair.apply([own], to: [name, phrase]).map(\.pronunciations.count) == [1, 2])
    }

    @Test(arguments: [
        ("posttraumatic", "post-traumatic", "ˌpoʊstɹɔˈmætɪk", "ˌpoʊsttɹəˈmætɪk", 2),
        // The Spanish *todos* are no *to-dos*, which are stressed at the end.
        ("todos", "to-dos", "ˌtuˈduz", "ˈtoʊdoʊs", 1),
    ])
    internal func `REQ-REV-15 a spelling with a hyphen is said alike where the stress is (D-509)`(
        asked: String, other: String, sound: String, theirs: String, sounds: Int
    ) throws {
        let pair = SoundPair(ours: sound, theirs: theirs, isTheirsFirst: true, spelling: asked)
        let entries = try [asked, other].map { try Self.entry($0, .word, sound, "cmudict") }
        #expect(SoundPair.apply([pair], to: entries).map(\.pronunciations.count) == [2, sounds])
    }

    @Test
    internal func `REQ-REV-15 a sound that another entry has comes with its sources (D-509)`()
        throws
    {
        let pair = Self.pair(Self.theirs, isTheirsFirst: true)
        let name = try Self.entry("Erdos", .name, Self.ours, "cmudict")
        let person = try Self.entry("Erdos", .person, Self.theirs, "wikipedia")
        #expect(
            Self.sounds(SoundPair.apply([pair], to: [name, person]))[0]
                == ["\(Self.theirs) wikipedia", "\(Self.ours) cmudict"])
        // One it has itself, behind: it comes first, once.
        let both = try SpellingReviewFixture.entry(
            "Erdos", .name, [(Self.ours, ["cmudict"]), (Self.theirs, ["wiktionary"])])
        #expect(
            Self.sounds(SoundPair.apply([pair], to: [both]))
                == [["\(Self.theirs) wiktionary", "\(Self.ours) cmudict"]])
    }

    @Test
    internal func `REQ-REV-15 two pairs of one sound both stay`() throws {
        let name = try Self.entry("Erdos", .name, Self.ours, "generated")
        let pairs = [
            Self.pair(Self.theirs, isTheirsFirst: true),
            Self.pair("ˈɛɹdəʃ", isTheirsFirst: false),
        ]
        #expect(
            Self.sounds(SoundPair.apply(pairs, to: [name])) == [
                ["\(Self.theirs) generated", "\(Self.ours) generated", "ˈɛɹdəʃ generated"]
            ])
    }

    @Test(arguments: [("Saoirse", true), ("Goncalves", false)])
    internal func `REQ-REV-17 an older name keeps its sound beside the nearest one (D-514)`(
        spelling: String, isAmerican: Bool
    ) throws {
        let older = "ɡənˈsɑlvəs"
        let nearest = "ˈɡoʊnsɑlvɪʃ"
        let name = try NearestRoundTests.name(
            spelling, [(older, ["generated"])], native: "wikidata")
        let said = { (right: [String], world: [String]) in
            Self.sounds(try NearestRoundTests.nearest(name, nearest, right: right, world: world))[0]
        }
        let both = isAmerican ? [older, nearest] : [nearest, older]
        // Whether the second reviewer finds the older one right too or not, both stay.
        for right in [[nearest], [nearest, older]] {
            #expect(try said(right, []) == both.map { "\($0) generated" })
        }
        // The older one alone is right: it stays alone.
        #expect(try said([older], []) == ["\(older) generated"])
        // A name that came with the names from around the world was never said otherwise.
        #expect(try said([nearest], [spelling]) == ["\(nearest) generated"])
    }
}
