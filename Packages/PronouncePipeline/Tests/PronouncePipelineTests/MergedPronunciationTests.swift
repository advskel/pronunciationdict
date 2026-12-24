import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the choices made among pronunciations that are joined or tie (D-215), which must not
/// depend on the order records arrive in or on a Dictionary's order (REQ-PIPE-2, R1-45, R1-46).
internal struct MergedPronunciationTests {
    /// Languages that could all give a borrowed word the same original text, out of order.
    private static let languages = ["sv", "nb", "da", "is", "nn", "fo", "de", "nl"]

    /// A Wiktionary record of *fjord* with one original-language text in each language.
    ///
    /// - Parameter languages: The language codes, in the order to write them.
    /// - Returns: The record with its source.
    /// - Throws: An error for a code or a record that is not valid.
    private static func fjord(in languages: [String]) throws -> SourcedRecord {
        var pronunciations = [RecordPronunciation(ipa: "fjɔɹd")]
        for code in languages {
            let language = try #require(LanguageTag(code))
            pronunciations.append(
                RecordPronunciation(ipa: "fjuːr", language: language, label: .original))
        }
        let record = try Record(spelling: "fjord", kind: .word, pronunciations: pronunciations)
        return MergeFixture.make("wiktionary", record)
    }

    @Test
    internal func `REQ-MRG-7 one text in several languages is ordered by language code (R1-45)`()
        throws
    {
        // Before D-136 the eight tied, and came out in a Dictionary's order: one of 40,320.
        let sorted = ["da", "de", "fo", "is", "nb", "nl", "nn", "sv"]
        for order in [Self.languages, Self.languages.reversed(), sorted] {
            let result = try MergeFixture.merge([try Self.fjord(in: order)])
            let entry = try #require(MergeFixture.entry(result, "fjord", .word))
            #expect(entry.pronunciations.map(\.language.code) == ["en-US"] + sorted)
            #expect(entry.pronunciations.map(\.label).dropFirst().allSatisfy { $0 == .original })
        }
    }

    @Test
    internal func `REQ-MRG-7 an article's American sound stands before the originals (R7-29)`()
        throws
    {
        let source = SourceCode(rawValue: "wiktionary")
        let profile = try #require(PipelineConstants.sourceProfiles[source])
        let french = try #require(LanguageTag("fr"))
        let given = [
            (RecordPronunciation(ipa: "bɛnˈjeɪ"), false),
            (RecordPronunciation(ipa: "bɛɲɛ", language: french, label: .original), false),
            // An article that joins the word behind its own sounds (D-415).
            (RecordPronunciation(ipa: "ˈbɛnjeɪ"), true),
        ]
        let merged = try given.map { pronunciation, isBehind in
            var unit = MergeUnit(
                source: source,
                profile: profile,
                spelling: "beignet",
                detail: nil,
                pronunciation: pronunciation,
                identity: try PronunciationIdentity.of(pronunciation, source: source)
            )
            unit.isBehind = isBehind
            return MergedPronunciation(units: [unit])
        }
        let ordered = MergedPronunciation.ordered(merged, hasContext: false)
        #expect(ordered.map(\.stored.pronunciation.ipa) == ["bɛnˈjeɪ", "ˈbɛnjeɪ", "bɛɲɛ"])
    }

    @Test
    internal func `REQ-MRG-7 the order of two pronunciations is never a tie (R1-45)`() throws {
        let source = SourceCode(rawValue: "wiktionary")
        let profile = try #require(PipelineConstants.sourceProfiles[source])
        let given = [("hi", "bɪɾ.jɑː.niː"), ("ur", "bɪɾ.jɑː.niː"), ("ur", "bɪɾ.jaː.niː")]
        let merged = try given.map { code, ipa in
            let language = try #require(LanguageTag(code))
            let pronunciation = RecordPronunciation(ipa: ipa, language: language)
            let unit = MergeUnit(
                source: source,
                profile: profile,
                spelling: "biryani",
                detail: nil,
                pronunciation: pronunciation,
                identity: try PronunciationIdentity.of(pronunciation, source: source)
            )
            return MergedPronunciation(units: [unit])
        }
        for first in merged.indices {
            for second in merged.indices where first != second {
                let forward = MergedPronunciation.precedes(merged[first], merged[second])
                let backward = MergedPronunciation.precedes(merged[second], merged[first])
                #expect(forward != backward)
            }
        }
        // The text decides before the language does (REQ-MRG-3, then D-136).
        #expect(MergedPronunciation.precedes(merged[2], merged[0]))
        #expect(MergedPronunciation.precedes(merged[0], merged[1]))
    }

    @Test
    internal func `REQ-MRG-4 of two labels one source sets, the first in code-point order (R1-46)`()
        throws
    {
        let place = { (ipa: String, label: PronunciationLabel) in
            try MergeFixture.labeled(
                try MergeFixture.specific(
                    "wikipedia", "Peabody", .place, [ipa], context: "Peabody, Massachusetts"),
                label)
        }
        let local = try place("ˈpibədi", .local)
        let own = try place("ˈpibɪdi", .own)
        let forward = try MergeFixture.merge([local, own])
        #expect(try MergeFixture.merge([own, local]) == forward)
        let pronunciations = try #require(forward.entries.first).entry.pronunciations
        // "local" comes before "self" (D-136); the form kept is the first in code-point order.
        #expect(pronunciations.map(\.label) == [.local])
        #expect(pronunciations.map(\.ipa) == ["ˈpibədi"])
        // A higher-ranked source's label still wins over a lower-ranked one's (D-114).
        let sayHow = try MergeFixture.labeled(
            try MergeFixture.specific(
                "sayhow", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
            .local)
        let ranked = try MergeFixture.merge([sayHow, own])
        #expect(try #require(ranked.entries.first).entry.pronunciations.map(\.label) == [.own])
    }

    @Test
    internal func `D-215 a joined pronunciation shows the text most of its sources give`() throws {
        // Wikipedia, the best source, writes a secondary stress; three sources write none.
        let mary = [
            try MergeFixture.name("wikipedia", "Mary", ["ˈmɛˌɹi"]),
            try MergeFixture.name("misaki_gold", "Mary", ["ˈmɛɹi"]),
            try MergeFixture.word("cmudict", "mary", ["ˈmɛɹi"]),
            try MergeFixture.name("moby", "Mary", ["ˈmɛɹi"]),
        ]
        for order in [mary, mary.reversed()] {
            let name = try #require(
                MergeFixture.entry(try MergeFixture.merge(order), "Mary", .name))
            #expect(name.pronunciations.map(\.ipa) == ["ˈmɛɹi"])
            // The order and the sources are still the best source's (REQ-MRG-3).
            #expect(
                name.pronunciations[0].sources.map(\.rawValue)
                    == ["wikipedia", "misaki_gold", "cmudict", "moby"])
        }
        // One source giving a text twice counts once, and of texts that as many sources give,
        // the best source's is shown, then the first in code-point order (D-112).
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "affixes", ["ˈæfəksəz"]),
            try MergeFixture.word("cmudict", "affixes", ["ˈæfɪksɪz"]),
            try MergeFixture.word("cmudict", "affixes", ["ˈæfɪksɪz"]),
            try MergeFixture.word("cmudict", "concluded", ["kənˈkludɪd", "kənˈkludəd"]),
            try MergeFixture.word("moby", "concluded", ["kənˈkludɪd"]),
        ])
        let ipa = { (spelling: String) in
            MergeFixture.entry(result, spelling, .word)?.pronunciations.map(\.ipa)
        }
        #expect(ipa("affixes") == ["ˈæfəksəz"])
        #expect(ipa("concluded") == ["kənˈkludɪd"])
    }

    @Test
    internal func `D-360 an entry of AI answers alone keeps its record's order`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("generated", "Katlyn", ["ˈkætlɪn", "ˈkeɪtlɪn"]),
            try MergeFixture.borrowed(
                "wiktionary", "fondue", .word, [], original: (language: "fr", ipa: "fɔ̃.dy")),
            try MergeFixture.word("generated", "fondue", ["fɑnˈdu", "ˈfɑndu"]),
        ])
        let katlyn = try #require(MergeFixture.entry(result, "Katlyn", .name))
        #expect(katlyn.pronunciations.map(\.ipa) == ["ˈkætlɪn", "ˈkeɪtlɪn"])
        #expect(katlyn.pronunciations.map(\.label) == [.aiAnswer, .aiAnswer])
        // A Wiktionary original beside AI answers alone still comes last (REQ-MRG-7).
        let fondue = try #require(MergeFixture.entry(result, "fondue", .word))
        #expect(fondue.pronunciations.map(\.ipa) == ["fɑnˈdu", "ˈfɑndu", "fɔ̃.dy"])
    }

    @Test
    internal func `D-360 an entry with another source's American pronunciation keeps REQ-MRG-3`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.name("generated", "Katlyn", ["ˈkætlɪn", "ˈkeɪtlɪn"]),
            try MergeFixture.name("wikipedia", "Katlyn", ["ˈkeɪtlɪn"]),
            try MergeFixture.name("generated", "Kaitlin", ["ˈkeɪtlɪn", "ˈkætlɪn"]),
            try MergeFixture.name("generated", "Kaitlin", ["ˈkætlɪn"]),
        ])
        let katlyn = try #require(MergeFixture.entry(result, "Katlyn", .name))
        #expect(katlyn.pronunciations.map(\.ipa) == ["ˈkeɪtlɪn", "ˈkætlɪn"])
        // Two records of AI answers that each put another sound first tie, and REQ-MRG-3's IPA
        // order decides.
        let kaitlin = try #require(MergeFixture.entry(result, "Kaitlin", .name))
        #expect(kaitlin.pronunciations.map(\.ipa) == ["ˈkeɪtlɪn", "ˈkætlɪn"])
    }
}
