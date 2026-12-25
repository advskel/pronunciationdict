import PronounceKit
import Testing

@testable import PronouncePipeline

/// The pinyin table's sounds in Chinese names (REQ-MRG-14, D-485, D-487).
@Suite
internal struct PinyinStepTests {
    /// The header of the list of Chinese names.
    private static let header = "spelling\tkind\tcontext\twhy\n"

    /// Last names with the share of their bearers who are Asian, as in the 2020 Census.
    private static let names = NameLists(
        surnames: [
            NameListEntry(name: "CHEN", rank: 1, asianShare: 0.95),
            NameListEntry(name: "LONG", rank: 2, asianShare: 0.03),
            NameListEntry(name: "LE", rank: 3, asianShare: 0.95),
        ],
        givenNames: []
    )

    /// A pronunciation of an entry.
    ///
    /// - Parameters:
    ///   - ipa: The sound.
    ///   - source: Its source.
    ///   - language: Its language's code.
    ///   - written: The native spelling, if any.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` when it breaks a rule.
    private static func sound(
        _ ipa: String, _ source: SourceCode, language: String = "en-US", written: String? = nil
    ) throws -> Pronunciation {
        let tag = try #require(LanguageTag(language))
        let isAnswer = source == PipelineConstants.generated
        return try Pronunciation(
            ipa: ipa,
            language: tag,
            label: tag.isAmericanEnglish ? (isAnswer ? .aiAnswer : .also) : .original,
            sources: [source],
            confidence: 0.9,
            written: written.map { NativeSpelling($0) }
        )
    }

    /// A row of the drop list for a name.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - ipa: Its wrong sound.
    ///   - line: The row's line.
    /// - Returns: The row, with Misaki's gold list as its source.
    private static func row(_ spelling: String, _ ipa: String, line: Int) -> DropRow {
        DropRow(
            line: line,
            spelling: spelling,
            kind: .name,
            context: "",
            language: .americanEnglish,
            ipa: ipa,
            source: PipelineConstants.misakiGold,
            reason: "letters",
            link: "link",
            checked: "2026-12-25"
        )
    }

    /// What the step makes of a name.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - american: Its American sounds, with their sources.
    ///   - native: Its native spellings, by language.
    ///   - rows: The rows of the list of Chinese names.
    ///   - drops: The drop list.
    /// - Returns: The American pronunciations.
    /// - Throws: When the entry or the list breaks a rule.
    private static func said(
        _ spelling: String,
        _ american: [(String, SourceCode)],
        native: [(String, String)] = [],
        rows: String = "",
        drops: DropList = .empty
    ) throws -> [Pronunciation] {
        let own = try american.map { try sound($0.0, $0.1) }
        let originals = try native.map { language, text in
            try sound("", PipelineConstants.wikidata, language: language, written: text)
        }
        let entry = try Entry(spelling: spelling, kind: .name, pronunciations: own + originals)
        var step = PinyinStep(
            list: try ChineseNames.read(header + rows, file: "pinyin.tsv"),
            names: names,
            drops: LateDrops(drops, names: [SpellingKeys.mergeKey(spelling)])
        )
        let made = try step.apply(to: [entry])
        return made.flatMap(\.pronunciations).filter(\.language.isAmericanEnglish)
    }

    @Test
    internal func `REQ-MRG-14 the table's sound takes the place of the AI's`() throws {
        let said = try Self.said(
            "Qian", [("tʃiˈɑn", PipelineConstants.generated)], native: [("zh", "钱")])
        #expect(said.map(\.ipa) == ["tʃjɛn"])
        #expect(said.map(\.sources) == [[PipelineConstants.pinyin]])
        #expect(said.map(\.label) == [.common])
        #expect(said.map(\.reviewed) == [true])
    }

    @Test
    internal func `REQ-MRG-14 a dictionary's sound follows the table's`() throws {
        let said = try Self.said(
            "Chen",
            [("tʃɛn", PipelineConstants.wiktionary), ("tʃeɪn", PipelineConstants.generated)],
            native: [("zh", "陈")])
        #expect(said.map(\.ipa) == ["tʃʌn", "tʃɛn"])
        #expect(said.map(\.label) == [.common, .also])
        #expect(said.map(\.note) == [nil, nil])
    }

    @Test
    internal func `REQ-MRG-14 a sound that is the table's already gets its source`() throws {
        let said = try Self.said(
            "Wu", [("wu", PipelineConstants.generated)], native: [("zh", "吴")])
        #expect(said.map(\.sources) == [[PipelineConstants.generated, PipelineConstants.pinyin]])
        #expect(said.map(\.label) == [.common])
    }

    @Test
    internal func `D-487 a name whose bearers are mostly not Asian keeps its own sound first`()
        throws
    {
        let said = try Self.said(
            "Long", [("lɔŋ", PipelineConstants.cmudict)], native: [("zh", "龙")])
        #expect(said.map(\.ipa) == ["lɔŋ", "lʊŋ"])
        #expect(said.map(\.note) == [nil, "Chinese name"])
    }

    @Test
    internal func `D-487 a name of another language too keeps its own unless it is listed`() throws
    {
        let native = [("vi", "Lê"), ("zh", "乐")]
        let own = [("leɪ", PipelineConstants.generated)]
        let shared = try Self.said("Le", own, native: native)
        #expect(shared.map(\.ipa) == ["leɪ", "lʌ"])
        let listed = try Self.said("Le", own, native: native, rows: "Le\tname\t\tshared\n")
        #expect(listed.map(\.ipa) == ["lʌ"])
    }

    @Test
    internal func `REQ-MRG-14 the override list's sound stays first`() throws {
        let said = try Self.said(
            "Chen", [("tʃɛn", PipelineConstants.override)], native: [("zh", "陈")])
        #expect(said.map(\.ipa) == ["tʃɛn", "tʃʌn"])
    }

    @Test
    internal func `REQ-MRG-14 a listed name needs no Chinese form, and others stay as they are`()
        throws
    {
        let own = [("ˌʃaʊˈwɑ", PipelineConstants.generated)]
        let unlisted = try Self.said("Xiaohua", own)
        #expect(unlisted.map(\.ipa) == ["ˌʃaʊˈwɑ"])
        let listed = try Self.said("Xiaohua", own, rows: "Xiaohua\tname\t\tunmarked\n")
        #expect(listed.map(\.ipa) == ["ˌʃjaʊˈhwɑ"])
        // Hsien has a Chinese form but is no pinyin.
        let other = try Self.said(
            "Hsien", [("ʃjɛn", PipelineConstants.generated)], native: [("zh", "贤")])
        #expect(other.map(\.sources) == [[PipelineConstants.generated]])
    }

    @Test
    internal func `REQ-MRG-14 a row that names no entry or breaks the format fails`() throws {
        #expect(
            throws: PipelineError.invalidRecord(
                file: "pinyin.tsv", line: 2, reason: "no entry has this name, or it is not pinyin")
        ) {
            _ = try Self.said(
                "Wu", [("wu", PipelineConstants.generated)], rows: "Zhao\tname\t\tunmarked\n")
        }
        for rows in ["Wu\tname\tunmarked\n", "Wu\tname\t\tother\n", "Wu\tnoun\t\tshared\n"] {
            #expect(throws: PipelineError.self, "\(rows)") {
                try ChineseNames.read(Self.header + rows, file: "f")
            }
        }
        let twice = "Wu\tname\t\tshared\nWu\tname\t\tunmarked\n"
        #expect(throws: PipelineError.self) {
            try ChineseNames.read(Self.header + twice, file: "f")
        }
        #expect(throws: PipelineError.self) { try ChineseNames.read("spelling\n", file: "f") }
    }

    @Test
    internal func `D-487 a mistake on the drop list leaves the name to the table`() throws {
        let drops = DropList(file: "drops.tsv", rows: [Self.row("Ci", "ˌsiˈaɪ", line: 2)])
        let made = try Self.said(
            "Ci", [("ˌsi ˈaɪ", PipelineConstants.misakiGold)], native: [("zh", "慈")], drops: drops)
        #expect(made.map(\.ipa) == ["tsʌ"])
        // A row whose source does not give the sound is stale.
        #expect(throws: PipelineError.self) {
            _ = try Self.said(
                "Ci", [("ˌsi ˈaɪ", PipelineConstants.cmudict)], native: [("zh", "慈")], drops: drops)
        }
    }

    @Test
    internal func `REQ-MRG-10 only a Chinese name's rows wait for the finished entries`() throws {
        let rows = [Self.row("Ci", "ki", line: 2), Self.row("gnocchi", "ki", line: 3)]
        let list = DropList(file: "drops.tsv", rows: rows)
        // Wikidata writes the tone: *Cí*, which joins *Ci* by its merge key.
        let chinese = try #require(LanguageTag("zh"))
        let native = RecordPronunciation(
            ipa: "", language: chinese, label: .original, written: NativeSpelling("慈"))
        let record = try Record(spelling: "Cí", kind: .name, pronunciations: [native])
        let form = SourcedRecord(
            source: PipelineConstants.wikidata, record: record, isNativeForm: true)
        let late = LateDrops(list, names: LateDrops.names(in: [form]))
        #expect(late.rest(of: list).rows.map(\.spelling) == ["gnocchi"])
        #expect(late.firstUnused?.spelling == "Ci")
    }
}
