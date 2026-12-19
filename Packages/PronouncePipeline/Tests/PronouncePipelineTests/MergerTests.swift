import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the merge on hand-written records (`05` §4, REQ-MRG-1 to -9, D-106 to D-114).
internal struct MergerTests {
    /// The records of *lead* in Misaki gold, AmEPD, and CMUdict.
    ///
    /// - Returns: The records.
    /// - Throws: `RecordError` for a bad record.
    private static func lead() throws -> [SourcedRecord] {
        [
            try MergeFixture.word("misaki_gold", "lead", ["lid"]),
            try MergeFixture.tagged(
                "amepd", "lead", [("lɛd", [.noun, .usage("metal")]), ("lid", [.noun, .verb])]),
            try MergeFixture.word("cmudict", "lead", ["lɛd", "lid"]),
        ]
    }

    /// The pronunciations of a record that the merge's result lacks (D-7).
    ///
    /// A pronunciation is kept when an entry of the record's merge key has one that counts as
    /// the same (REQ-MRG-2) and credits the record's source.
    ///
    /// - Parameters:
    ///   - sourced: A record that was merged, with American pronunciations.
    ///   - result: The merge's result.
    /// - Returns: The IPA of each pronunciation that is not in the result with its source.
    /// - Throws: `IPAError` for a pronunciation that is not valid.
    private static func pronunciationsMissing(
        of sourced: SourcedRecord, from result: MergeResult
    ) throws -> [String] {
        let mergeKey = SpellingKeys.mergeKey(sourced.record.spelling)
        let kept = result.entries.map(\.entry)
            .filter { SpellingKeys.mergeKey($0.spelling) == mergeKey }
            .flatMap(\.pronunciations)
            .filter { $0.sources.contains(sourced.source) }
            .compactMap(\.americanIPA)
        var missing: [String] = []
        for pronunciation in sourced.record.pronunciations {
            let given = try AmericanIPA(pronunciation.ipa)
            if !kept.contains(where: { $0.isSameSound(as: given) }) {
                missing.append(pronunciation.ipa)
            }
        }
        return missing
    }

    @Test
    internal func `REQ-MRG-1 one entry for each merge key, kind, and context`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("misaki_gold", "O'Brien", ["oʊˈbɹaɪən"]),
            try MergeFixture.name("override", "O’Brien", ["oʊˈbɹaɪən"]),
            try MergeFixture.specific(
                "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
            try MergeFixture.specific(
                "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Kansas"),
            try MergeFixture.name("misaki_gold", "Peabody", ["ˈpiˌbɑdi"]),
        ])
        #expect(result.entries.count == 4)
        let obrien = try #require(MergeFixture.entry(result, "O’Brien", .name))
        #expect(obrien.pronunciations.count == 1)
        #expect(obrien.pronunciations[0].sources.map(\.rawValue) == ["override", "misaki_gold"])
    }

    @Test
    internal func `REQ-MRG-2 lead is one word with two pronunciations and their notes`() throws {
        let result = try MergeFixture.merge(Self.lead())
        let lead = try #require(MergeFixture.entry(result, "lead", .word))
        #expect(lead.pronunciations.map(\.ipa) == ["lid", "lɛd"])
        #expect(lead.pronunciations.map(\.label) == [.common, .also])
        #expect(lead.pronunciations.map(\.note) == ["noun, verb", "noun: metal"])
        #expect(lead.pronunciations.map(\.confidence) == [0.90, 0.80])
        #expect(
            lead.pronunciations[0].sources.map(\.rawValue) == ["misaki_gold", "amepd", "cmudict"])
    }

    @Test
    internal func `REQ-MRG-2 of texts one source each gives, the best source's is stored`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("cmudict", "affixes", ["ˈæˌfɪksɪz"]),
            try MergeFixture.word("misaki_gold", "affixes", ["ˈæfəksəz"]),
            try MergeFixture.word("amepd", "invite", ["ˌɪnˈvaɪt"]),
            try MergeFixture.word("misaki_silver", "invite", ["ɪnˈvaɪt"]),
        ])
        #expect(
            MergeFixture.entry(result, "affixes", .word)?.pronunciations.map(\.ipa) == ["ˈæfəksəz"])
        #expect(
            MergeFixture.entry(result, "invite", .word)?.pronunciations.map(\.ipa) == ["ɪnˈvaɪt"])
    }

    @Test
    internal func `D-112 a tie in the best source keeps the first IPA in code-point order`() throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.word("cmudict", "concluded", ["kənˈkludɪd", "kənˈkludəd"]),
            try MergeFixture.word("cmudict", "to", ["tu", "tɪ", "tə"]),
        ])
        let concluded = try #require(MergeFixture.entry(result, "concluded", .word))
        #expect(concluded.pronunciations.map(\.ipa) == ["kənˈkludəd"])
        #expect(MergeFixture.entry(result, "to", .word)?.pronunciations.map(\.ipa) == ["tu", "tə"])
    }

    @Test
    internal func `REQ-MRG-3 order is best rank, then more families, then IPA text`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "either", ["ˈaɪðɚ", "ˈiðɚ"]),
            try MergeFixture.word("cmudict", "either", ["ˈiðɚ", "ˈiðɚz"]),
            try MergeFixture.word("wiktionary", "either", ["ˈiðɚz"]),
            try MergeFixture.word("moby", "either", ["ˈaɪzɚ"]),
        ])
        let either = try #require(MergeFixture.entry(result, "either", .word))
        #expect(either.pronunciations.map(\.ipa) == ["ˈiðɚ", "ˈaɪðɚ", "ˈiðɚz", "ˈaɪzɚ"])
    }

    @Test
    internal func `REQ-MRG-5 confidence counts a family once`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("amepd", "one", ["wʌn"]),
            try MergeFixture.word("cmudict", "one", ["wʌn"]),
            try MergeFixture.word("misaki_gold", "two", ["tu"]),
            try MergeFixture.word("misaki_silver", "two", ["tu"]),
            try MergeFixture.word("misaki_silver", "three", ["θɹi"]),
            try MergeFixture.word("cmudict", "three", ["θɹi"]),
            try MergeFixture.word("override", "four", ["fɔɹ"]),
            try MergeFixture.word("moby", "five", ["faɪv"]),
        ])
        let confidence = { (spelling: String) in
            MergeFixture.entry(result, spelling, .word)?.pronunciations.first?.confidence
        }
        #expect(confidence("one") == 0.80)
        #expect(confidence("two") == 0.90)
        #expect(confidence("three") == 0.90)
        #expect(confidence("four") == 1.00)
        #expect(confidence("five") == 0.90)
    }

    @Test
    internal func `REQ-MRG-7 original-language pronunciations come last, labeled original`()
        throws
    {
        let german = try #require(LanguageTag("de"))
        let original = RecordPronunciation(ipa: "ˈaɪ̯nʃpɛnɐ", language: german, label: .original)
        let other = RecordPronunciation(ipa: "ˈaɪnʃpɛnɐ", language: german)
        let record = try Record(
            spelling: "Einspänner",
            kind: .word,
            pronunciations: [RecordPronunciation(ipa: "ˈaɪnˌspɛnɚ"), original, other]
        )
        let result = try MergeFixture.merge([
            SourcedRecord(source: SourceCode(rawValue: "wiktionary"), record: record),
            try MergeFixture.word("moby", "Einspanner", ["ˈaɪnspɛnɚ"]),
        ])
        let entry = try #require(MergeFixture.entry(result, "Einspänner", .word))
        #expect(entry.pronunciations.map(\.label) == [.american, .original, .original])
        #expect(entry.pronunciations.map(\.ipa) == ["ˈaɪnˌspɛnɚ", "ˈaɪnʃpɛnɐ", "ˈaɪ̯nʃpɛnɐ"])
    }

    @Test
    internal func `REQ-MRG-8 the spelling comes from the best case-aware source`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_silver", "ipod", ["ˈaɪpɑd"]),
            try MergeFixture.word("moby", "iPod", ["ˈaɪpɑd"]),
            MergeFixture.make(
                "voa",
                try Record(
                    spelling: "Lodz",
                    kind: .place,
                    pronunciations: [RecordPronunciation(ipa: "wutʃ")],
                    context: "Łódź, Poland",
                    detail: "city in Poland"
                )
            ),
            try MergeFixture.specific(
                "wikipedia", "Łódź", .place, ["wutʃ"], context: "Łódź, Poland"),
        ])
        #expect(MergeFixture.entry(result, "iPod", .word) != nil)
        let city = try #require(MergeFixture.entry(result, "Łódź", .place))
        #expect(city.detail == "city in Poland")
    }

    @Test
    internal func `D-106 of one source's spellings, fewer capitals, then the first sound`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "US", ["ʌs"]),
            try MergeFixture.word("misaki_gold", "us", ["ʌs"]),
            try MergeFixture.word("misaki_gold", "-able", ["ˈʌbəl"]),
            try MergeFixture.word("misaki_gold", "able", ["ˈeɪbəl"]),
            try MergeFixture.word("cmudict", "able", ["ˈeɪbəl"]),
            try MergeFixture.word("misaki_gold", "ab", ["æb"]),
            try MergeFixture.word("misaki_gold", "áb", ["æb"]),
        ])
        #expect(MergeFixture.entry(result, "us", .word) != nil)
        // D-146: -able keeps its hyphen in the merge key, so it stays its own entry.
        #expect(MergeFixture.entry(result, "able", .word)?.pronunciations.count == 1)
        #expect(MergeFixture.entry(result, "-able", .word) != nil)
        #expect(MergeFixture.entry(result, "ab", .word) != nil)
        #expect(result.entries.count == 4)
    }

    @Test
    internal func `D-107 a name with no case-aware source is capitalized, a word is not`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.name("amepd", "o'neal", ["oʊˈnil"]),
            try MergeFixture.word("cmudict", "koch", ["kɑtʃ"]),
            try MergeFixture.word("cmudict", "zymurgy", ["ˈzaɪmɚdʒi"]),
        ])
        #expect(MergeFixture.entry(result, "O'Neal", .name)?.detail == "surname")
        #expect(MergeFixture.entry(result, "Koch", .name)?.detail == "surname")
        #expect(MergeFixture.entry(result, "zymurgy", .word) != nil)
    }

    @Test
    internal func `REQ-MRG-9 reviewed is false only for the AI answers alone`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("generated", "zorbly", ["ˈzɔɹbli"]),
            try MergeFixture.word("generated", "flarn", ["flɑɹn"]),
            try MergeFixture.word("cmudict", "flarn", ["flɑɹn"]),
        ])
        let zorbly = try #require(MergeFixture.entry(result, "zorbly", .word)?.pronunciations.first)
        #expect(!zorbly.reviewed)
        #expect(zorbly.confidence == 0.90)
        let flarn = try #require(MergeFixture.entry(result, "flarn", .word)?.pronunciations.first)
        #expect(flarn.reviewed)
        #expect(flarn.confidence == 0.90)
    }

    @Test
    internal func `D-7 nothing is discarded, whatever order the records arrive in`() throws {
        let records =
            try Self.lead() + [
                try MergeFixture.word("misaki_gold", "polish", ["ˈpɑlɪʃ"]),
                try MergeFixture.name("misaki_gold", "Polish", ["ˈpoʊlɪʃ"]),
                try MergeFixture.word("cmudict", "polish", ["ˈpɑlɪʃ", "ˈpoʊlɪʃ", "ˈpoʊləs"]),
                try MergeFixture.word("cmudict", "koch", ["kɑtʃ", "koʊk"]),
                try MergeFixture.word("misaki_silver", "koch", ["kɔk"]),
                try MergeFixture.word("generated", "zorbly", ["ˈzɔɹbli"]),
            ]
        let result = try MergeFixture.merge(records)
        #expect(try MergeFixture.merge(records.reversed()) == result)
        let half = records.count / 2
        let swapped: [SourcedRecord] = Array(records[half...]) + Array(records[..<half])
        #expect(try MergeFixture.merge(swapped) == result)
        // R1-52: every pronunciation of every record is in the output, with its source.
        for sourced in records {
            let missing = try Self.pronunciationsMissing(of: sourced, from: result)
            #expect(missing.isEmpty, "\(sourced.source) \(sourced.record.spelling): \(missing)")
        }
        #expect(MergeFixture.entry(result, "Koch", .name)?.pronunciations.count == 3)
        // The check itself fails for a pronunciation or a source the output lacks.
        let absent = [
            try MergeFixture.word("moby", "lead", ["lid"]),
            try MergeFixture.word("cmudict", "lead", ["lɪd"]),
        ]
        for sourced in absent {
            #expect(try Self.pronunciationsMissing(of: sourced, from: result).count == 1)
        }
    }

    @Test
    internal func `REQ-PIPE-3 an unknown source or an invalid pronunciation fails the merge`()
        throws
    {
        // R1-50: the message names P-SRC, whose codes it lists, not the manifest.
        let known = PipelineConstants.sourcesByRank.map(\.rawValue).sorted()
        let unranked = PipelineError.unrankedSource(code: "goodreads", known: known)
        #expect(throws: unranked) {
            try MergeFixture.merge([try MergeFixture.word("goodreads", "book", ["bʊk"])])
        }
        #expect(unranked.description.hasPrefix("the merge has no rank for the source goodreads."))
        #expect(unranked.description.contains("P-SRC"))
        #expect(unranked.description.contains("amepd, cmudict, generated, misaki_gold"))
        #expect(!unranked.description.contains("manifest"))
        let local = try MergeFixture.word("override", "marry", ["ˈmæɹi"])
        let moved = SourcedRecord(source: SourceCode(rawValue: "cmudict"), record: local.record)
        #expect(throws: PipelineError.self) { try MergeFixture.merge([moved]) }
    }
}
