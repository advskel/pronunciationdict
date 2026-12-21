import Foundation
import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of `gaps` on the fixture dictionary (REQ-GEN-1, REQ-GEN-2, REQ-GEN-6, D-316, D-317,
/// D-319, D-323, D-324, D-386, D-389).
@Suite(.timeLimit(.minutes(1)))
internal struct GapsRunnerTests {
    /// The fixture dictionary.
    private static let fixture = EvaluationTests.repository.appendingPathComponent(
        "data/fixtures/dictionary.sqlite")

    /// Reads the fixture as `gaps` reads the last build.
    ///
    /// - Parameter answered: The keys accepted chunks answer.
    /// - Returns: The snapshot.
    /// - Throws: `PipelineError` if it cannot be read.
    private static func snapshot(answered: Set<String> = []) async throws -> DictionarySnapshot {
        try await DictionarySnapshot.read(url: fixture, answered: answered, exampleKeys: ["the"])
    }

    /// A filter over the fixture.
    ///
    /// - Parameters:
    ///   - accepted: The accepted chunks.
    ///   - pending: The lines of the chunks waiting.
    /// - Returns: The filter.
    /// - Throws: An error if the fixture cannot be read.
    private static func filter(
        accepted: AcceptedChunks = AcceptedChunks(chunks: []), pending: [GapLine] = []
    ) async throws -> GapFilter {
        GapFilter(
            snapshot: try await snapshot(),
            dictionary: try DictionaryReader(url: fixture),
            accepted: accepted,
            pending: pending
        )
    }

    /// The lines a filter takes from a list, in order.
    ///
    /// - Parameters:
    ///   - lines: The lines offered.
    ///   - list: Their list.
    ///   - filter: The filter.
    /// - Returns: The spellings taken.
    /// - Throws: `PipelineError` if the dictionary cannot be read.
    private static func taken(_ lines: [GapLine], list: GapList, filter: inout GapFilter)
        async throws -> [String]
    {
        var kept: [String] = []
        for line in lines where try await filter.takes(line, list: list) {
            kept.append(line.text)
        }
        return kept
    }

    @Test
    internal func `D-316 a place is listed when its name has no entry`() async throws {
        var filter = try await Self.filter()
        let lines = [
            GapLine(spelling: "Worcester", context: "Worcester, Ohio"),
            GapLine(spelling: "Springfield", context: "Springfield, Illinois"),
            GapLine(spelling: "Springfield", context: "Springfield, Ohio"),
            GapLine(spelling: "Springfield", context: "Springfield, Ohio"),
        ]
        #expect(
            try await Self.taken(lines, list: .places, filter: &filter) == [
                "Springfield | Springfield, Illinois", "Springfield | Springfield, Ohio",
            ])
    }

    @Test
    internal func `D-352 a place whose context a sourced place entry has is not listed`()
        async throws
    {
        var filter = try await Self.filter()
        // Cairo, Illinois has a place entry; a place stored under part of its name, as
        // Wikipedia stores New Melle, Missouri as Melle, is found by its context alone.
        let lines = [
            GapLine(spelling: "Old Cairo", context: "Cairo, Illinois"),
            GapLine(spelling: "Old Cairo", context: "Old Cairo, Illinois"),
        ]
        #expect(
            try await Self.taken(lines, list: .places, filter: &filter) == [
                "Old Cairo | Old Cairo, Illinois"
            ])
    }

    @Test
    internal func `D-324 an entry only the AI answers give counts as none`() async throws {
        #expect(try await Self.snapshot().keys.contains("rizz"))
        let snapshot = try await Self.snapshot(answered: ["rizz", "worcester"])
        #expect(!snapshot.keys.contains("rizz"))
        #expect(snapshot.keys.contains("worcester"))
    }

    @Test
    internal func `REQ-GEN-6 answered and waiting spellings are skipped, across lists`()
        async throws
    {
        let record = try Record(
            spelling: "Kaur", kind: .name, pronunciations: [RecordPronunciation(ipa: "kɔɹ")])
        let place = try Record(
            spelling: "Raynham",
            kind: .place,
            pronunciations: [RecordPronunciation(ipa: "ˈɹeɪnəm")],
            context: "Raynham, Massachusetts"
        )
        let accepted = AcceptedChunks(chunks: [
            (ChunkName(list: .places, number: 1), [place]),
            (ChunkName(list: .surnames, number: 1), [record]),
        ])
        var filter = try await Self.filter(accepted: accepted, pending: [GapLine(spelling: "Guo")])
        let places = [
            GapLine(spelling: "Raynham", context: "Raynham, Massachusetts"),
            GapLine(spelling: "Raynham", context: "Raynham, Maine"),
        ]
        #expect(
            try await Self.taken(places, list: .places, filter: &filter) == [
                "Raynham | Raynham, Maine"
            ])
        let names = ["Kaur", "Guo", "Raynham", "Diallo"].map { GapLine(spelling: $0) }
        // D-323: a spelling an earlier list answers is skipped in later lists.
        #expect(try await Self.taken(names, list: .givenNames, filter: &filter) == ["Diallo"])
    }

    @Test
    internal func `D-317 words the lookup answers or that are not plain letters are skipped`()
        async throws
    {
        var filter = try await Self.filter()
        let words = ["walks", "worcseter", "don't", "x-ray", "mp3", "zindagi", "café", "walk"]
            .map { GapLine(spelling: $0) }
        #expect(
            try await Self.taken(words, list: .words, filter: &filter) == ["zindagi", "café"])
        #expect(GapFilter.isPlainLetters("naive"))
        #expect(!GapFilter.isPlainLetters("ice cream"))
        #expect(!GapFilter.isPlainLetters("Ωmega"))
    }

    @Test
    internal func `D-386 drug words step 3 builds are skipped, but not step 4's corrections`()
        async throws
    {
        var filter = try await Self.filter()
        let words = ["walks", "worcseter", "Zindagi", "walk"].map { GapLine(spelling: $0) }
        #expect(
            try await Self.taken(words, list: .drugs, filter: &filter) == ["worcseter", "Zindagi"])
    }

    @Test
    internal func `D-386 a brand of words the dictionary has is skipped`() async throws {
        var filter = try await Self.filter()
        let brands = ["Worcester Walk", "Walk-Worcester", "Zindagi Walk", "Worcester", "Walks"]
            .map { GapLine(spelling: $0) }
        #expect(
            try await Self.taken(brands, list: .brands, filter: &filter) == [
                "Zindagi Walk", "Walks",
            ])
    }

    @Test
    internal func `D-389 a feature is listed once a name, and a name of known words is skipped`()
        async throws
    {
        var filter = try await Self.filter()
        let features = [
            GapLine(spelling: "Worcester", context: "Worcester County, Massachusetts"),
            GapLine(spelling: "Zindagi", context: "Zindagi River"),
            GapLine(spelling: "Zindagi", context: "Zindagi Lake, Ohio"),
            GapLine(spelling: "Worcester Walk", context: "Worcester Walk Creek"),
        ]
        #expect(
            try await Self.taken(features, list: .features, filter: &filter) == [
                "Zindagi | Zindagi River"
            ])
        let names = ["Walk Worcester", "Zindagi Walk", "Zindagi"].map { GapLine(spelling: $0) }
        #expect(
            try await Self.taken(names, list: .notableNames, filter: &filter) == ["Zindagi Walk"])
        #expect(GapList.features.kind == .place)
        #expect(GapList.notableNames.kind == .name)
        #expect(GapList.food.kind == .word && GapList.fiction.kind == .word)
    }

    @Test
    internal func `D-345 words with no vowel letter are skipped`() async throws {
        var filter = try await Self.filter()
        let words = ["shh", "pfft", "Hmm", "zindagi", "rhythm"].map { GapLine(spelling: $0) }
        #expect(
            try await Self.taken(words, list: .words, filter: &filter) == ["zindagi", "rhythm"])
        #expect(GapFilter.hasVowelLetter("Émile"))
        #expect(!GapFilter.hasVowelLetter("psst"))
    }

    @Test
    internal func `D-319 canaries are of the chunk's kind, picked by its seed, never an example`()
        async throws
    {
        let snapshot = try await Self.snapshot()
        let words = try #require(snapshot.canaries[.word])
        #expect(!words.contains { $0.line.spelling == "the" })
        #expect(words.allSatisfy { $0.line.context.isEmpty && !$0.accepted.isEmpty })
        let places = try #require(snapshot.canaries[.place])
        #expect(places.allSatisfy { !$0.line.context.isEmpty })
        let name = ChunkName(list: .words, number: 3)
        let lines = [GapLine(spelling: "zindagi")]
        let first = try GapsRunner.canaries(for: name, lines: lines, pool: words)
        #expect(first.count == PipelineConstants.canariesPerChunk)
        #expect(try GapsRunner.canaries(for: name, lines: lines, pool: words) == first)
        let other = try GapsRunner.canaries(
            for: ChunkName(list: .words, number: 4), lines: lines, pool: words)
        #expect(other != first)
        let mixed = GapsRunner.placing(first.map(\.line), among: lines, name: name)
        #expect(mixed.count == 6)
        #expect(mixed == GapsRunner.placing(first.map(\.line), among: lines, name: name))
        #expect(throws: PipelineError.self) {
            try GapsRunner.canaries(for: name, lines: lines, pool: [])
        }
    }

    @Test
    internal func `D-323 a Census name is written with name capitals`() throws {
        let list = try NameList(
            rows: [["NAME", "RANK"], ["MCALLISTER", "2"], ["KAUR", "1"]], file: "names")
        #expect(ListSource.nameLines(list).map(\.spelling) == ["Kaur", "McAllister"])
    }
}
