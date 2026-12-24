import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of how a meaning is written that the review adds, or gives another kind (REQ-REV-12,
/// D-455).
internal struct MeaningCapitalsTests {
    /// A meaning that is added, with the spelling it is to have.
    private struct Added {
        /// The spellings that the line lists.
        let listed: [String]

        /// The meaning's kind.
        let kind: EntryKind

        /// Its description.
        let detail: String

        /// Its pronunciation.
        let ipa: String

        /// Its spelling.
        let spelling: String

        /// Makes a case.
        ///
        /// - Parameters:
        ///   - listed: The spellings that the line lists.
        ///   - kind: The meaning's kind.
        ///   - detail: Its description.
        ///   - ipa: Its pronunciation.
        ///   - spelling: Its spelling.
        init(
            _ listed: [String],
            _ kind: EntryKind,
            _ detail: String,
            _ ipa: String,
            _ spelling: String
        ) {
            self.listed = listed
            self.kind = kind
            self.detail = detail
            self.ipa = ipa
            self.spelling = spelling
        }
    }

    /// A meaning that gets another kind, with the spelling it is to have.
    private struct Changed {
        /// The kind it had.
        let before: EntryKind

        /// The spelling it had.
        let own: String

        /// The kind it gets.
        let now: EntryKind

        /// The description it gets, if any.
        let detail: String?

        /// Its spelling.
        let spelling: String

        /// Makes a case.
        ///
        /// - Parameters:
        ///   - before: The kind it had.
        ///   - own: The spelling it had.
        ///   - now: The kind it gets.
        ///   - detail: The description it gets, if any.
        ///   - spelling: Its spelling.
        init(
            _ before: EntryKind,
            _ own: String,
            _ now: EntryKind,
            _ detail: String?,
            _ spelling: String
        ) {
            self.before = before
            self.own = own
            self.now = now
            self.detail = detail
            self.spelling = spelling
        }
    }

    /// The words that Wiktionary has in small letters, in these tests.
    private static let ordinary = Set(
        ["mercury", "cardamom", "molotov", "sat", "bleu", "bartholin"]
            .map { ExactText(SpellingKeys.mergeKey($0)) })

    /// The rules for a spelling with some entries, each of another kind.
    ///
    /// - Parameter spellings: The entries' spellings.
    /// - Returns: The rules.
    /// - Throws: `EntryError`.
    private static func capitals(_ spellings: [String]) throws -> MeaningCapitals {
        let kinds: [EntryKind] = [.name, .fiction, .title]
        return MeaningCapitals(
            SpellingReviewFixture.spelling(
                try zip(spellings, kinds).map { spelling, kind in
                    try SpellingReviewFixture.entry(spelling, kind, [("ɑ", ["cmudict"])])
                }),
            ordinaryWords: ordinary)
    }

    @Test
    internal func `REQ-REV-12 an added meaning is written as what it is`() throws {
        let cases = [
            // Said by the names of its letters, or named by the first letters of its words.
            Added(["Dea"], .organization, "US drug police", "ˌdiˌiˈeɪ", "DEA"),
            Added(
                ["Nepa"], .word, "National Environmental Policy Act, a US law", "ˈnipə", "NEPA"),
            // What has a name of its own has its capitals, as another entry has them.
            Added(["mora"], .place, "City in Sweden", "ˈmʊɹə", "Mora"),
            Added(["Mccain", "McCain"], .brand, "Canadian food company", "məˈkeɪn", "Mccain"),
            Added(["new york"], .title, "Song by Paloma Faith", "nu ˈjɔɹk", "New York"),
            // A word stands as the line has it, or in small letters where it has them.
            Added(["mora"], .word, "unit of sound", "ˈmɔɹə", "mora"),
            Added(["Mercury"], .science, "silver metal", "ˈmɝkjɚi", "mercury"),
            Added(["Antes"], .word, "before, in Spanish", "ˈɑnteɪs", "antes"),
            Added(["Cordon"], .word, "as in cordon bleu", "kɔɹˈdoʊn", "cordon"),
            Added(["Molotov"], .word, "Molotov cocktail, a firebomb", "ˈmɑlətɔf", "Molotov"),
            Added(["Cochin"], .word, "large breed of chicken", "ˈkoʊtʃɪn", "Cochin"),
            // A comma before "in" and a common noun name no language.
            Added(["Yorker"], .word, "a ball at the feet, in cricket", "ˈjɔɹkɚ", "Yorker"),
            Added(["SAT"], .word, "sat down", "sæt", "SAT"),
        ]
        for added in cases {
            let addition = ReviewAddition(
                kind: added.kind.code, detail: added.detail, series: nil, ipa: added.ipa)
            let spelling = try Self.capitals(added.listed).spelling(of: addition, kind: added.kind)
            #expect(spelling == added.spelling, "\(added.detail)")
        }
    }

    @Test
    internal func `REQ-REV-12 another kind brings its capitals, or takes them`() throws {
        let cases = [
            Changed(.word, "saunders", .name, nil, "Saunders"),
            Changed(.word, "mediterranean sea", .place, nil, "Mediterranean Sea"),
            Changed(.word, "iPhone", .brand, nil, "iPhone"),
            Changed(.word, "takin", .science, "Species of mammal", "takin"),
            Changed(.place, "Mercury", .science, "Planet nearest the Sun", "Mercury"),
            Changed(.name, "Cardamom", .word, "Spice", "cardamom"),
            Changed(.name, "Molotov", .word, "part of Molotov cocktail", "Molotov"),
            Changed(.name, "SAT", .word, "sat down", "SAT"),
            Changed(.title, "Soave", .word, "Dry white Italian wine", "Soave"),
            Changed(.brand, "Mercury", .medicine, "Once a treatment", "Mercury"),
            // No other kind, so nothing changes.
            Changed(.name, "mercury", .name, "surname", "mercury"),
        ]
        for changed in cases {
            let entry = try SpellingReviewFixture.entry(
                changed.own, changed.before, [("ɑ", ["cmudict"])])
            var fix = ReviewFix(of: 1)
            fix.kind = changed.now.code
            fix.detail = changed.detail
            let spelling = try Self.capitals([changed.own]).spelling(of: entry, fixedBy: fix)
            #expect(spelling == changed.spelling, "\(changed.own)")
        }
        // The capitals of another entry of the spelling come before those of each word.
        let entry = try SpellingReviewFixture.entry("macfarlane", .word, [("ɑ", ["cmudict"])])
        var fix = ReviewFix(of: 1)
        fix.kind = "name"
        let known = try Self.capitals(["macfarlane", "MacFarlane"])
        #expect(known.spelling(of: entry, fixedBy: fix) == "MacFarlane")
    }

    @Test
    internal func `REQ-REV-12 the review writes its meanings so`() throws {
        let dea = try SpellingReviewFixture.entry("Dea", .name, [("ˈdiə", ["cmudict"])])
        let answer = try SpellingReviewFixture.accepted(to: [dea]) { _ in
            """
            "add": [{"kind": "organization", "detail": "US drug police", "ipa": "ˌdiˌiˈeɪ"}]
            """
        }
        let outcome = SpellingReviewFixture.apply([dea], answers: [answer], agreeing: true)
        #expect(outcome.entries.map(\.spelling) == ["Dea", "DEA"])
        let word = try SpellingReviewFixture.entry("Cardamom", .name, [("ˈkɑɹdəməm", ["moby"])])
        let fix = try SpellingReviewFixture.accepted(to: [word]) { _ in
            #""fix": [{"m": 1, "kind": "word", "detail": "Spice"}]"#
        }
        let fixed = SpellingReviewFixture.apply(
            [word], answers: [fix], ordinary: ["cardamom"]
        ) { _ in .agreed }
        #expect(fixed.entries.map(\.spelling) == ["cardamom"])
    }
}
