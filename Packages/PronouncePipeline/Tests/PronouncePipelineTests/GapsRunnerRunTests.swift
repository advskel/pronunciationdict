import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of a whole run of `gaps` on a small repository over the fixture dictionary (REQ-GEN-1,
/// REQ-GEN-2, P-GEN-2, P-GEN-3, P-GEN-5, P-GEN-7, D-319, D-323, R4-45).
@Suite(.timeLimit(.minutes(2)))
internal struct GapsRunnerRunTests {
    /// Wikidata's answer with two brands (D-386).
    private static let brandAnswer = """
        {"results": {"bindings": [
        {"label": {"value": "CeraVe"}, "s": {"value": "3"}},
        {"label": {"value": "Audi AG"}, "s": {"value": "80"}}]}}
        """

    /// Wikidata's answers for the lists of D-389 and D-403: a feature whose name the fixture has,
    /// one label each for the food, the fiction, and the names, a fictional name of two words
    /// with its universe, and a Pokémon species.
    private static let wikidataAnswers: [String: (name: String, data: Data)] = [
        "wikidata_us_features": (
            "us.json",
            WikidataRowsTests.answer([
                WikidataRows.Row(
                    item: "Q1", label: "Worcester County", count: 40, state: "Massachusetts")
            ])
        ),
        "wikidata_food": (
            "food.json", WikidataRowsTests.answer([(label: "tteokbokki", count: 42)])
        ),
        "wikidata_fiction": (
            "fiction.json", WikidataRowsTests.answer([(label: "Galadriel", count: 48)])
        ),
        "wikidata_names": (
            "names.json", WikidataRowsTests.answer([(label: "Cholmondeley", count: 94)])
        ),
        "wikidata_universes": (
            "universes.json",
            WikidataRowsTests.answer([
                WikidataRows.Row(
                    item: "Q1", label: "Ahsoka Tano", count: 38, universe: "Star Wars Legends")
            ])
        ),
        "wikidata_pokemon": (
            "pokemon.json", WikidataRowsTests.answer([(label: "Snorlax", count: 30)])
        ),
    ]

    /// The fixture dictionary.
    internal static let fixture = EvaluationTests.repository.appendingPathComponent(
        "data/fixtures/dictionary.sqlite")

    /// MTGJSON's card types with one plane (D-403).
    private static let cardTypes = #"{"data": {"plane": {"subTypes": ["Ravnica"]}}}"#

    /// The header of the Census file of places, the columns `PlaceList` reads (D-315).
    private static let placesHeader = "SUMLEV,FUNCSTAT,NAME,STNAME,POPESTIMATE2025"

    /// A MessagePack list of two items.
    private static let listOfTwo: UInt8 = 0x92

    /// A MessagePack map of two pairs.
    private static let mapOfTwo: UInt8 = 0x82

    /// The type byte of a MessagePack list with a four-byte length.
    private static let array32: UInt8 = 0xdd

    /// The bytes of array32's length.
    private static let lengthBytes = 4

    /// The bits in a byte.
    private static let byteBits = 8

    /// The made-up words the tests ask: "zu" and three letters, none a key of the fixture or
    /// near one.
    ///
    /// - Parameter count: How many.
    /// - Returns: The words.
    private static func madeUpWords(_ count: Int) -> [String] {
        let letters = Array("bdfgklmnpstv")
        return (0..<count).map { number in
            var word = "zu"
            var rest = number
            for _ in 0..<3 {
                word.append(letters[rest % letters.count])
                rest /= letters.count
            }
            return word
        }
    }

    /// Wordfreq's file holding one frequency of words, written as array32 so that it may hold
    /// more than P-GEN-7's words.
    ///
    /// - Parameter words: The words, most frequent first.
    /// - Returns: The gzip file.
    private static func wordList(_ words: [String]) -> Data {
        var bytes: [UInt8] = [listOfTwo, mapOfTwo]
        bytes += TestFiles.pack("format") + TestFiles.pack("cB") + TestFiles.pack("version") + [1]
        let count = UInt32(words.count)
        bytes.append(array32)
        bytes += (0..<lengthBytes).reversed().map { index in
            UInt8(truncatingIfNeeded: count >> (byteBits * index))
        }
        for word in words {
            bytes += TestFiles.pack(word)
        }
        return TestFiles.gzip(Data(bytes), name: nil)
    }

    /// A repository with the lists of P-GEN-5 and the instructions.
    ///
    /// Both name lists are the fixture `first-names.xlsx`, whose five names the fixture lacks,
    /// so the surnames give one chunk and the given names, already waiting, none. The drugs are
    /// the fixture `drugsatfda.zip`, the brands *CeraVe* and *Audi AG* (D-386), and the lists of
    /// D-389 and D-403 `wikidataAnswers`, `cardTypes`, and one name listed by hand.
    ///
    /// - Parameters:
    ///   - words: The words of wordfreq's list.
    ///   - places: The rows of the Census file of places after its header.
    /// - Returns: The repository.
    /// - Throws: An error when a file cannot be written.
    internal static func root(words: [String], places: [String]) throws -> TemporaryRoot {
        let root = try TemporaryRoot()
        let csv = ([placesHeader] + places).joined(separator: "\n") + "\n"
        let files: [String: (name: String, data: Data)] = [
            "us_places": ("sub-est2025.csv", Data(csv.utf8)),
            "census_last_names": ("l.xlsx", Fixture.data("first-names.xlsx")),
            "census_first_names": ("f.xlsx", Fixture.data("first-names.xlsx")),
            "word_frequency": ("w.gz", wordList(words)),
            "drugs_at_fda": ("d.zip", Fixture.data("drugsatfda.zip")),
            "wikidata_brands": ("b.json", Data(brandAnswer.utf8)),
            "mtgjson_types": ("types.json", Data(cardTypes.utf8)),
        ].merging(wikidataAnswers) { first, _ in first }
        try root.writeManifest(files, several: WorldNamesTests.peopleAnswers)
        for (code, answers) in WorldNamesTests.peopleAnswers {
            for file in answers {
                try root.write(file.data, to: "data/raw/\(code)/\(file.name)")
            }
        }
        try root.write(Data("Worcester\n".utf8), to: PipelineConstants.namesPath)
        for (code, file) in files {
            try root.write(file.data, to: "data/raw/\(code)/\(file.name)")
        }
        try root.write(
            Data("# Instructions\n\nVersion 3, December 19, 2026.\n".utf8),
            to: "data/generated/INSTRUCTIONS.md")
        try root.write(
            Data("universe\tseries\tscope\nStar Wars Legends\tStar Wars\tevery\n".utf8),
            to: PipelineConstants.seriesTablePath)
        try root.write(
            Data("name\tseries\nKvothe\tThe Kingkiller Chronicle\n".utf8),
            to: PipelineConstants.fictionalNamesPath)
        return root
    }

    /// Runs `gaps` on a repository over the fixture.
    ///
    /// - Parameters:
    ///   - root: The repository.
    ///   - count: How many chunks to write.
    ///   - headwords: The file of headwords, if any (D-446).
    /// - Returns: The lines printed.
    /// - Throws: `PipelineError` when the run fails.
    internal static func run(_ root: TemporaryRoot, count: Int, headwords: URL?)
        async throws -> [String]
    {
        var runner = GapsRunner(root: root.url)
        runner.headwords = headwords
        runner.dictionary = fixture
        return try await runner.run(count: count)
    }

    /// The names of the chunks a run wrote, in the order it printed them.
    ///
    /// - Parameter printed: The lines printed.
    /// - Returns: The names.
    internal static func written(_ printed: [String]) -> [String] {
        printed.compactMap { line in
            line.contains(" canaries), ") ? line.components(separatedBy: ":").first : nil
        }
    }

    @Test
    internal func `P-GEN-2 P-GEN-5 the lists come in order, in chunks of 200, until none is left`()
        async throws
    {
        let root = try Self.root(
            words: Self.madeUpWords(450), places: ["162,A,Peabody city,Massachusetts,50000"])
        let printed = try await Self.run(root, count: 11, headwords: nil)
        // Peabody has an entry, and the given names are the surnames already waiting.
        #expect(
            Self.written(printed) == [
                "surnames-1", "words-1", "words-2", "words-3", "drugs-1", "brands-1", "food-1",
                "fiction-1", "notable-names-1", "fictional-names-1",
            ])
        // D-403: the two words of the longest-known name, the species, the name listed by hand,
        // and Magic's plane.
        #expect(
            printed.contains(
                "fictional-names-1: 10 lines (5 and 5 canaries), "
                    + "data/work/gaps/fictional-names-1.txt"))
        // D-389: the feature's name has an entry, so the features give no chunk.
        #expect(
            printed.contains(
                "notable-names-1: 6 lines (1 and 5 canaries), data/work/gaps/notable-names-1.txt"))
        // D-386: the brands' chunk holds the most sitelinks first.
        #expect(
            printed.contains("brands-1: 7 lines (2 and 5 canaries), data/work/gaps/brands-1.txt"))
        #expect(
            printed.contains("words-1: 205 lines (200 and 5 canaries), data/work/gaps/words-1.txt"))
        #expect(
            printed.contains("words-3: 55 lines (50 and 5 canaries), data/work/gaps/words-3.txt"))
        // `/generate all` stops on this line, which claims nothing of the headwords (D-446).
        #expect(printed.last == "No gaps are left in the other lists of P-GEN-5.")
        let full = try await Self.run(
            try Self.root(words: Self.madeUpWords(450), places: []), count: 2, headwords: nil)
        #expect(!full.contains { $0.hasPrefix("No gaps are left") })
    }

    @Test
    internal func `REQ-GEN-2 D-319 five canaries of two families are placed among the lines`()
        async throws
    {
        let root = try Self.root(words: Self.madeUpWords(200), places: [])
        _ = try await Self.run(root, count: 2, headwords: nil)
        let chunk = PendingChunk(name: ChunkName(list: .words, number: 1), root: root.url)
        let lines = try chunk.lines()
        let canaries = try chunk.canaries()
        #expect(canaries.count == 5)
        let positions = canaries.compactMap { canary in lines.firstIndex(of: canary.line) }
        #expect(positions.count == 5)
        // Not all at the end, nor all at the start.
        #expect(Set(positions) != Set(lines.indices.suffix(5)))
        #expect(Set(positions) != Set(lines.indices.prefix(5)))
        let reader = try DictionaryReader(url: Self.fixture)
        for canary in canaries {
            let entries = try await reader.entries(
                forKey: SpellingKeys.searchKey(canary.line.spelling))
            let pronunciations =
                entries
                .filter { $0.kind == .word }
                .flatMap(\.pronunciations)
                .filter { canary.accepted.contains($0.ipa) }
            #expect(!pronunciations.isEmpty, "\(canary.line.spelling)")
            for pronunciation in pronunciations {
                let families = Set(
                    pronunciation.sources.map { source in
                        PipelineConstants.sourceProfiles[source]?.family ?? source.rawValue
                    })
                // REQ-GEN-2: given by two source families or more.
                #expect(families.count >= 2, "\(canary.line.spelling)")
            }
        }
    }

    @Test
    internal func `D-323 a new chunk's number follows the accepted and the waiting ones`()
        async throws
    {
        let root = try Self.root(words: Self.madeUpWords(10), places: [])
        let accepted = [
            ("surnames-4", #"{"spelling": "Kaur", "kind": "name", "prons": [{"ipa": "kɔɹ"}]}"#),
            ("words-7", #"{"spelling": "rizzler", "kind": "word", "prons": [{"ipa": "ˈɹɪzlɚ"}]}"#),
        ]
        for (name, line) in accepted {
            try root.write(Data((line + "\n").utf8), to: "data/generated/\(name).jsonl")
        }
        #expect(Self.written(try await Self.run(root, count: 1, headwords: nil)) == ["surnames-5"])
        let second = try await Self.run(root, count: 1, headwords: nil)
        #expect(second.first?.hasPrefix("surnames-5 waits: 10 of 10 lines unanswered") == true)
        #expect(Self.written(second) == ["words-8"])
    }

    @Test
    internal func `P-GEN-7 only the most frequent 100,000 words are considered`() async throws {
        // "walk" has an entry, so each copy is passed over; the made-up word comes after them.
        let word = Self.madeUpWords(1)
        let last = Array(repeating: "walk", count: 99_999) + word
        #expect(
            Self.written(
                try await Self.run(try Self.root(words: last, places: []), count: 4, headwords: nil)
            ) == [
                "surnames-1", "words-1", "drugs-1", "brands-1",
            ])
        let past = Array(repeating: "walk", count: 100_000) + word
        let printed = try await Self.run(
            try Self.root(words: past, places: []), count: 8, headwords: nil)
        // The drugs and the brands follow the words (D-386), then D-389's lists and D-403's.
        #expect(
            Self.written(printed) == [
                "surnames-1", "drugs-1", "brands-1", "food-1", "fiction-1", "notable-names-1",
                "fictional-names-1",
            ])
        #expect(printed.last == "No gaps are left in the other lists of P-GEN-5.")
    }

    @Test
    internal func `REQ-GEN-2 gaps fails for a list whose pool cannot give P-GEN-3 canaries`()
        async throws
    {
        // The fixture has too few places that two source families give.
        let root = try Self.root(words: [], places: ["162,A,Zorbaton city,Ohio,900"])
        await #expect {
            try await Self.run(root, count: 1, headwords: nil)
        } throws: { error in
            guard case PipelineError.badChunk(let message) = error else {
                return false
            }
            return message.hasPrefix("Only ") && message.contains("places-1")
                && message.contains("P-GEN-3")
        }
        #expect(PendingChunk.names(root: root.url).isEmpty)
        #expect(throws: PipelineError.self) {
            try GapsRunner.canaries(
                for: ChunkName(list: .words, number: 1),
                lines: [],
                from: CanaryPools(
                    all: Array(
                        repeating: Canary(line: GapLine(spelling: "a"), accepted: ["ə"]), count: 4),
                    first: [],
                    firstCount: 0
                )
            )
        }
    }
}
