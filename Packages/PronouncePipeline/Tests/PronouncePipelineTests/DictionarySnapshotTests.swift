import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of what `gaps` reads from the last build as the lookup's steps 3 and 4: the lookup's
/// own rules from PronounceKit, over the entries and keys from sources other than the AI answers
/// (D-317, D-324, D-351, D-353, D-354).
@Suite(.timeLimit(.minutes(1)))
internal struct DictionarySnapshotTests {
    /// CMUdict, a source other than the AI answers.
    private static let cmudict = PipelineConstants.cmudict

    /// The sources the stand-in dictionaries use.
    private static let sources = [
        (PipelineConstants.wiktionary, 7), (cmudict, 9), (SourceCode.generated, 11),
    ].map { code, rank in
        DictionarySource(
            code: code,
            name: code.rawValue,
            rank: rank,
            license: "l",
            url: "u",
            version: "v",
            credit: "c"
        )
    }

    /// The folder the test's dictionaries are written in, kept while the test runs, since a
    /// snapshot keeps its dictionary open.
    private let root: TemporaryRoot

    /// Makes the test's folder.
    ///
    /// - Throws: An error when the folder cannot be made.
    internal init() throws {
        root = try TemporaryRoot()
    }

    /// An entry of one American pronunciation, with an original-language one if given.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - ipa: The American pronunciation.
    ///   - sources: Its sources.
    ///   - context: The context, empty for a word or name.
    ///   - original: An original-language pronunciation from Wiktionary and its language, if any.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func entry(
        _ spelling: String,
        _ kind: EntryKind,
        _ ipa: String,
        _ sources: [SourceCode],
        context: String = "",
        original: (ipa: String, language: String)? = nil
    ) throws -> Entry {
        var pronunciations = [
            try Pronunciation(
                ipa: ipa,
                language: .americanEnglish,
                label: .common,
                sources: sources,
                confidence: 0.9
            )
        ]
        if let original, let language = LanguageTag(original.language) {
            pronunciations.append(
                try Pronunciation(
                    ipa: original.ipa,
                    language: language,
                    label: .original,
                    sources: [PipelineConstants.wiktionary],
                    confidence: 0.9
                ))
        }
        return try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: pronunciations,
            context: context
        )
    }

    /// *would* from CMUdict and the surname *Woldu*, which tie at 0.5 for *wolud* and are equally
    /// popular, so that only leaving *Woldu* out lets step 4 correct.
    ///
    /// - Parameters:
    ///   - woldu: The sources of *Woldu*'s American pronunciation.
    ///   - original: Whether *Woldu* also has an original from Wiktionary.
    /// - Returns: The entries.
    /// - Throws: `EntryError` for a broken rule.
    private static func wouldAndWoldu(_ woldu: [SourceCode], original: Bool = false) throws
        -> [(entry: Entry, popularity: Int)]
    {
        [
            (try entry("would", .word, "wʊd", [cmudict]), 200),
            (
                try entry(
                    "Woldu",
                    .name,
                    "ˈwoʊldu",
                    woldu,
                    original: original ? ("wɔldu", "am") : nil
                ),
                200
            ),
        ]
    }

    /// Writes a dictionary of some entries in the test's folder and reads it as `gaps` does.
    ///
    /// - Parameters:
    ///   - entries: The entries, each with its popularity, which every key of it takes.
    ///   - answered: The keys accepted chunks answer.
    /// - Returns: The snapshot.
    /// - Throws: An error when the dictionary cannot be written or read.
    private func snapshot(_ entries: [(entry: Entry, popularity: Int)], answered: Set<String>)
        async throws -> DictionarySnapshot
    {
        var rows: [String: SearchKeyRow] = [:]
        var indexed: [IndexedEntry] = []
        for (sort, item) in entries.enumerated() {
            let keys = EntryKey.keys(of: item.entry).map(\.key)
            indexed.append(IndexedEntry(entry: item.entry, sort: sort, keys: keys))
            for key in keys where rows[key] == nil {
                rows[key] = SearchKeyRow(
                    key: key, popularity: item.popularity, display: item.entry.spelling)
            }
        }
        let url = root.url.appendingPathComponent("\(UUID().uuidString).sqlite")
        try DictionaryWriter.write(
            DictionaryContents(
                dataVersion: "2026-12-19",
                sources: Self.sources,
                entries: indexed,
                searchKeys: rows.values.sorted { first, second in
                    Array(first.key.utf8).lexicographicallyPrecedes(second.key.utf8)
                }
            ),
            to: url)
        return try await DictionarySnapshot.read(url: url, answered: answered, exampleKeys: [])
    }

    @Test
    internal func `D-351 step 4 in gaps leaves out keys only the AI answers give`() async throws {
        let generated = try await self.snapshot(
            try Self.wouldAndWoldu([.generated]), answered: ["woldu"])
        #expect(try await generated.lookupAnswers("wolud"))
        #expect(!generated.keys.contains("woldu"))
        // The same entry from another source ties with *would*: no automatic correction.
        let sourced = try await self.snapshot(
            try Self.wouldAndWoldu([Self.cmudict, .generated]), answered: ["woldu"])
        #expect(try await !sourced.lookupAnswers("wolud"))
        #expect(sourced.keys.contains("woldu"))
    }

    @Test
    internal func `D-351 an entry with only AI answers and a Wiktionary original is AI-only`()
        async throws
    {
        let snapshot = try await self.snapshot(
            try Self.wouldAndWoldu([.generated], original: true), answered: ["woldu"])
        #expect(try await snapshot.lookupAnswers("wolud"))
        #expect(!snapshot.keys.contains("woldu"))
    }

    @Test
    internal func `D-351 an AI-only place's context key and alias are left out too`()
        async throws
    {
        let place = try Self.entry(
            "Ada", .place, "ˈeɪdə", [.generated], context: "Ada, Ohio")
        let snapshot = try await self.snapshot([(place, 64)], answered: ["ada"])
        for key in ["ada", "adaohio", "adaoh"] {
            #expect(!snapshot.keys.contains(key), "\(key)")
        }
        // *adaohoi* is one swap from the context's key, which step 4 no longer holds.
        #expect(try await !snapshot.lookupAnswers("adaohoi"))
        let sourced = try Self.entry(
            "Ada", .place, "ˈeɪdə", [Self.cmudict], context: "Ada, Ohio")
        let kept = try await self.snapshot([(sourced, 64)], answered: ["ada"])
        #expect(kept.keys.contains("adaohio"))
        #expect(try await kept.lookupAnswers("adaohoi"))
    }

    @Test
    internal func `D-354 step 3 in gaps builds no form from an AI-only base`() async throws {
        // R4-45: *rizzes* would be built from the AI word *rizz*.
        let generated = try await self.snapshot(
            [(try Self.entry("rizz", .word, "ɹɪz", [.generated]), 64)], answered: ["rizz"])
        #expect(try await !generated.lookupAnswers("rizzes"))
        let sourced = try await self.snapshot(
            [(try Self.entry("rizz", .word, "ɹɪz", [Self.cmudict]), 64)], answered: [])
        #expect(try await sourced.lookupAnswers("rizzes"))
    }

    @Test
    internal func `D-353 gaps corrects a tie as the lookup does`() async throws {
        // *would* is 42 more popular than the sourced *Woldu*: step 4 corrects *wolud*.
        let entries: [(entry: Entry, popularity: Int)] = [
            (try Self.entry("would", .word, "wʊd", [Self.cmudict]), 150),
            (try Self.entry("Woldu", .name, "ˈwoʊldu", [Self.cmudict]), 108),
        ]
        let snapshot = try await self.snapshot(entries, answered: [])
        #expect(try await snapshot.lookupAnswers("wolud"))
    }

    @Test
    internal func `REQ-WF-7 gaps asks for no word that the pinyin table says`() async throws {
        let snapshot = try await self.snapshot(
            [(try Self.entry("would", .word, "wʊd", [Self.cmudict]), 150)], answered: [])
        #expect(try await snapshot.lookupAnswers("zhenyi"))
        #expect(try await snapshot.buildsHeadword("Zhenyi"))
        // *banana* is three pinyin syllables too, but not clearly pinyin.
        #expect(try await !snapshot.lookupAnswers("banana"))
        #expect(try await !snapshot.buildsHeadword("banana"))
    }

    @Test
    internal func `REQ-GEN-2 the pinyin table is no family of a canary`() throws {
        let table = try Self.entry("Wang", .name, "wɑŋ", [Self.cmudict, .pinyin])
        #expect(DictionarySnapshot.canary(of: table) == nil)
        let both = try Self.entry("Wang", .name, "wɑŋ", [Self.cmudict, PipelineConstants.moby])
        #expect(DictionarySnapshot.canary(of: both) != nil)
    }
}
