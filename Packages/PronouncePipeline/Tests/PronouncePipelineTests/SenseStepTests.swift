import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the last step of the merge, which splits a word by the review's answers (REQ-REV-1,
/// REQ-REV-4, D-430, D-437, D-438).
internal struct SenseStepTests {
    /// The records of *bass*: a noun either way, and a surname.
    ///
    /// - Returns: The records.
    /// - Throws: An error if a record breaks a rule.
    private static func bass() throws -> [SourcedRecord] {
        [
            try MergeFixture.tagged(
                "wiktionary",
                "bass",
                [
                    ("bæs", [.noun, .usage("fish")]), ("beɪs", [.noun, .verb, .usage("sound")]),
                ]),
            MergeFixture.make(
                "wikipedia",
                try Record(
                    spelling: "Bass",
                    kind: .name,
                    pronunciations: [RecordPronunciation(ipa: "bæs", tags: [.usage("fish")])]
                )
            ),
        ]
    }

    /// One group of an answer.
    ///
    /// - Parameters:
    ///   - parts: The parts of speech's codes.
    ///   - ipas: The sounds.
    ///   - hint: The hint, if any.
    /// - Returns: The group.
    private static func group(_ parts: [String], _ ipas: [String], hint: String? = nil)
        -> SenseGroup
    {
        SenseGroup(
            sounds: ipas.map { SenseSound(ipa: $0, lang: nil) }, parts: parts, hint: hint)
    }

    /// Merges records with one word's answer.
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - spelling: The word.
    ///   - groups: The answer's groups.
    /// - Returns: The result.
    /// - Throws: `PipelineError` when the merge fails.
    private static func merge(
        _ records: [SourcedRecord], _ spelling: String, _ groups: [SenseGroup]
    ) throws(PipelineError) -> MergeResult {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.senses = SenseAnswers([SenseAnswer(spelling: spelling, groups: groups)])
        return try merger.merge(records)
    }

    /// Each entry as "kind sense detail: sounds with notes", in `sort` order.
    ///
    /// - Parameter result: The result.
    /// - Returns: The lines.
    private static func lines(_ result: MergeResult) -> [String] {
        result.entries.map(\.entry).map { entry in
            let said = entry.pronunciations.map { pronunciation in
                pronunciation.ipa + (pronunciation.note.map { " (\($0))" } ?? "")
            }
            return [entry.kind.code, PronunciationTag.text(of: entry.sense), entry.detail]
                .compactMap(\.self).joined(separator: " | ") + ": " + said.joined(separator: ", ")
        }
    }

    /// An English entry of Wiktionary with a pronunciation.
    ///
    /// - Parameters:
    ///   - word: The headword.
    ///   - partOfSpeech: The part of speech.
    ///   - etymology: The etymology's number.
    /// - Returns: The entry.
    private static func reading(_ word: String, _ partOfSpeech: String, etymology: Int)
        -> WiktionaryReading
    {
        WiktionaryReading(
            spelling: word,
            kind: .word,
            partOfSpeech: partOfSpeech,
            etymology: etymology,
            pronunciations: (try? AmericanIPA("moʊ")).map { [($0, [])] } ?? [],
            link: nil
        )
    }

    @Test
    internal func `REQ-REV-4 a word is an entry for each group, in the answer's order`() throws {
        let result = try Self.merge(
            Self.bass(),
            "bass",
            [
                Self.group(["noun"], ["beɪs"], hint: "sound"),
                Self.group(["noun"], ["bæs"], hint: "fish"),
            ])
        // The surname loses the word's hint.
        #expect(
            Self.lines(result) == [
                "word | noun | sound: beɪs", "word | noun | fish: bæs", "name: bæs",
            ])
        #expect(result.review.split == 1)
        #expect(result.review.questions.isEmpty)
        #expect(result.searchKeys.map(\.key) == ["bass"])
    }

    @Test
    internal func `REQ-REV-4 without a split a word stays one entry, its notes without labels`()
        throws
    {
        let effect = try MergeFixture.tagged(
            "amepd", "effect", [("ɪˈfɛkt", [.verb]), ("ˈɪfɛkt", [.noun, .usage("strong form")])])
        #expect(
            try Self.lines(Self.merge([effect], "effect", [])) == [
                "word: ɪˈfɛkt, ˈɪfɛkt (when stressed)"
            ])
        // Not asked yet, it keeps what the sources say.
        let asked = try MergeFixture.merge([effect])
        #expect(Self.lines(asked) == ["word: ɪˈfɛkt (verb), ˈɪfɛkt (noun: when stressed)"])
        #expect(asked.review.questions.map(\.spelling) == ["effect"])
        #expect(
            asked.review.questions.first?.line(number: 1)
                == "1 | effect | 1 ɪˈfɛkt (verb), 2 ˈɪfɛkt (noun: strong form)")
    }

    @Test
    internal func `REQ-REV-4 a sound can be in two groups, and one no group knows joins the first`()
        throws
    {
        let address = try MergeFixture.tagged(
            "amepd",
            "address",
            [("əˈdɹɛs", [.verb]), ("ˈædɹɛs", [.noun]), ("ˈeɪdɹɛs", [])])
        let result = try Self.merge(
            [address],
            "address",
            [Self.group(["verb"], ["əˈdɹɛs"]), Self.group(["noun"], ["ˈædɹɛs", "əˈdɹɛs"])])
        #expect(
            Self.lines(result) == ["word | verb: əˈdɹɛs, ˈeɪdɹɛs", "word | noun: ˈædɹɛs, əˈdɹɛs"])
    }

    @Test
    internal func `REQ-REV-4 with a group's sound gone the word stays whole, and it is counted`()
        throws
    {
        let result = try Self.merge(
            Self.bass(), "bass", [Self.group(["noun"], ["bæs"]), Self.group(["noun"], ["bɑs"])])
        #expect(result.entries.filter { $0.entry.kind == .word }.count == 1)
        #expect(result.review.staleSounds == 1)
        #expect(result.review.whole == 1)
    }

    @Test
    internal func `REQ-REV-4 an original-language sound goes with its group`() throws {
        let resume = try MergeFixture.borrowed(
            "wiktionary", "resume", .word, ["ɹɪˈzum", "ˈɹɛzəˌmeɪ"], original: ("fr", "ʁe.zy.me"))
        let noun = SenseGroup(
            sounds: [
                SenseSound(ipa: "ˈɹɛzəˌmeɪ", lang: nil), SenseSound(ipa: "ʁe.zy.me", lang: "fr"),
            ],
            parts: ["noun"],
            hint: nil
        )
        let result = try Self.merge([resume], "resume", [Self.group(["verb"], ["ɹɪˈzum"]), noun])
        #expect(Self.lines(result) == ["word | verb: ɹɪˈzum", "word | noun: ˈɹɛzəˌmeɪ, ʁe.zy.me"])
    }

    @Test
    internal func `REQ-REV-4 a group with an original-language sound alone is none`() throws {
        let resume = try MergeFixture.borrowed(
            "wiktionary", "resume", .word, ["ɹɪˈzum", "ˈɹizum"], original: ("fr", "ʁe.zy.me"))
        let noun = SenseGroup(
            sounds: [SenseSound(ipa: "ʁe.zy.me", lang: "fr")], parts: ["noun"], hint: nil)
        let result = try Self.merge(
            [resume], "resume", [Self.group(["verb"], ["ɹɪˈzum", "ˈɹizum"]), noun])
        #expect(Self.lines(result) == ["word: ɹɪˈzum, ˈɹizum, ʁe.zy.me"])
        #expect(result.review.whole == 1 && result.review.split == 0)
    }

    @Test
    internal func `REQ-REV-4 the word's description goes to the noun alone`() throws {
        // The first sound is the verb's and the noun's; a description is of a thing.
        let bass = try MergeFixture.tagged(
            "wiktionary", "bass", [("bæs", [.noun, .verb]), ("beɪs", [.noun])])
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.senses = SenseAnswers([
            SenseAnswer(
                spelling: "bass",
                groups: [
                    Self.group(["verb"], ["bæs"]), Self.group(["noun"], ["bæs"]),
                    Self.group(["noun"], ["beɪs"]),
                ])
        ])
        merger.categories = CategoryAnswers(
            spellings: [
                SpellingCategories(
                    key: "bass",
                    spelling: "bass",
                    meanings: [CategoryFixture.meaning(.word, "bæs", detail: "Fish of the sea")])
            ],
            topics: [],
            series: [:]
        )
        #expect(
            Self.lines(try merger.merge([bass])) == [
                "word | verb: bæs", "word | noun | Fish of the sea: bæs", "word | noun: beɪs",
            ])
    }

    @Test
    internal func `D-438 the override list's order and notes come first`() throws {
        let the = [
            try MergeFixture.tagged(
                "override",
                "the",
                [("ðə", [.usage("before consonants")]), ("ði", [.usage("before vowels")])]),
            try MergeFixture.tagged("misaki_gold", "the", [("ði", [])]),
            try MergeFixture.tagged("amepd", "the", [("ði", [.determiner, .usage("stressed")])]),
        ]
        let lines = ["word: ðə (before consonants), ði (before vowels)"]
        #expect(try Self.lines(MergeFixture.merge(the)) == lines)
        #expect(try Self.lines(Self.merge(the, "the", [])) == lines)
        // A group's first sound stays behind the override list's.
        let split = [Self.group(["noun"], ["ði", "ðə"]), Self.group(["verb"], ["ði"])]
        #expect(
            try Self.merge(the, "the", split).entries.first?.entry.pronunciations.map(\.ipa)
                == ["ðə", "ði"])
    }

    @Test
    internal func `REQ-REV-1 what is asked`() throws {
        let plain = { (word: String) in
            try MergeFixture.tagged("cmudict", word, [("moʊ", []), ("maʊ", [])])
        }
        var merger = Merger(names: MergeFixture.names, wordRanks: ["row": 100])
        merger.evidence.headwords = HeadwordMeanings(readings: [
            // Two etymologies with sounds of their own, however rare the word.
            Self.reading("mow", "noun", etymology: 1), Self.reading("mow", "noun", etymology: 2),
            // Two parts of speech count for a popular word only.
            Self.reading("row", "noun", etymology: 1), Self.reading("row", "verb", etymology: 1),
            Self.reading("tow", "noun", etymology: 1), Self.reading("tow", "verb", etymology: 1),
            Self.reading("low", "noun", etymology: 1),
        ])
        let result = try merger.merge(["mow", "row", "tow", "low"].map(plain))
        #expect(result.review.questions.map(\.spelling) == ["row", "mow"])
    }
}
