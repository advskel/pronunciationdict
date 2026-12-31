import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the main sounds that are set by hand (REQ-MRG-18, D-541).
internal struct MainSoundsTests {
    /// The repository's folder, found from this file's place in it.
    private static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// A table's text.
    ///
    /// - Parameter rows: The first five columns of each row.
    /// - Returns: The text.
    private static func table(_ rows: [[String]]) -> String {
        let rest = Array(repeating: "x", count: PipelineConstants.mainSoundsColumns.count - 5)
        return ([PipelineConstants.mainSoundsColumns] + rows.map { $0 + rest })
            .map { $0.joined(separator: "\t") + "\n" }
            .joined()
    }

    /// The first word's entry after a merge with a table.
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - row: The row's first five columns.
    /// - Returns: The sounds of the entries, each with its label and note.
    /// - Throws: An error when the merge fails.
    private static func sounds(_ records: [SourcedRecord], _ row: [String]) throws -> [String] {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.mainSounds = try MainSounds.read(table([row]), file: "t")
        return try merger.merge(records).entries.flatMap(\.entry.pronunciations).map { sound in
            "\(sound.ipa) \(sound.label.code)"
        }
    }

    /// The common sounds of an entry, and then the others, after a merge in which *route* has two
    /// main sounds and *envelope* another one.
    ///
    /// - Parameters:
    ///   - spelling: The entry's spelling.
    ///   - source: Its source.
    ///   - ipas: Its sounds.
    /// - Returns: The sounds, those that are common with an asterisk.
    /// - Throws: An error when the merge fails.
    private static func form(_ spelling: String, _ source: String, _ ipas: [String]) throws
        -> [String]
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.mainSounds = try MainSounds.read(
            table([
                ["route", "word", "ɹut, ɹaʊt", "", ""],
                ["envelope", "word", "ˈɛnvəˌloʊp, ˈɑnvəˌloʊp", "ˈɑnvəˌloʊp", ""],
            ]),
            file: "t")
        let result = try merger.merge([
            MergeFixture.word("wiktionary", "route", ["ɹut", "ɹaʊt"]),
            MergeFixture.word("wiktionary", "envelope", ["ˈɛnvəˌloʊp"]),
            MergeFixture.word(source, spelling, ipas),
        ])
        let entry = try #require(result.entries.map(\.entry).first { $0.spelling == spelling })
        return entry.pronunciations.map { $0.ipa + ($0.label == .common ? "*" : "") }
    }

    @Test
    internal func `REQ-MRG-18 a word's main sounds come first, each common`() throws {
        let pecan = try MergeFixture.word(
            "wiktionary", "pecan", ["pəˈkɑn", "ˈpɪkæn", "piˈkɑn", "ˈpikæn"])
        #expect(
            try Self.sounds([pecan], ["pecan", "word", "piˈkɑn, pəˈkɑn, ˈpikæn", "", ""]) == [
                "piˈkɑn common", "pəˈkɑn common", "ˈpikæn common", "ˈpɪkæn also",
            ])
        // A row of one sound only moves it, and the sound that was common is no longer.
        #expect(
            try Self.sounds([pecan], ["pecan", "word", "ˈpikæn", "", ""]).prefix(2) == [
                "ˈpikæn common", "pəˈkɑn also",
            ])
    }

    @Test
    internal func `REQ-MRG-18 a sound that no source has is added, as the override list's`() throws
    {
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.mainSounds = try MainSounds.read(
            Self.table([["visa", "word", "ˈvizə, ˈvisə", "ˈvisə", "ˈvizə"]]), file: "t")
        let result = try merger.merge([MergeFixture.word("moby", "visa", ["ˈvizə"])])
        let sounds = try #require(result.entries.first?.entry.pronunciations)
        #expect(sounds.map(\.ipa) == ["ˈvizə", "ˈvisə"])
        #expect(sounds.last?.sources == [PipelineConstants.override])
    }

    @Test(arguments: [
        ("routes", ["ɹuts", "ɹʊts"], ["ɹuts*", "ɹaʊts*", "ɹʊts"]),
        // A verb's form keeps its own order.
        ("routing", ["ˈɹaʊtɪŋ", "ˈɹutɪŋ"], ["ˈɹaʊtɪŋ*", "ˈɹutɪŋ*"]),
        // It comes from *envelop*, and is said as no form of *envelope*.
        ("enveloped", ["ɪnˈvɛləpt"], ["ɪnˈvɛləpt*"]),
        ("escape route", ["ɛˈskeɪp ˌɹut"], ["ɛˈskeɪp ˌɹut*", "ɛˈskeɪp ˌɹaʊt*"]),
        ("route-step", ["ˈɹut ˈstɛp"], ["ˈɹut ˈstɛp*", "ˈɹaʊt ˈstɛp*"]),
        ("push envelope", ["ˈpʊʃ ˌɛnvəloʊp"], ["ˈpʊʃ ˌɛnvəloʊp*", "ˈpʊʃ ˌɑnvəloʊp*"]),
        ("trout", ["tɹaʊt"], ["tɹaʊt*"]),
    ])
    internal func `REQ-MRG-18 a form or a phrase has the main sounds of its word`(
        spelling: String, ipas: [String], expected: [String]
    ) throws {
        #expect(try Self.form(spelling, "moby", ipas) == expected)
    }

    @Test
    internal func `REQ-MRG-18 a phrase that only the AI says stays as it is`() throws {
        #expect(try Self.form("route palm", "generated", ["ˈɹut ˈpɑm"]) == ["ˈɹut ˈpɑm"])
    }

    @Test(arguments: [
        ["pecan", "word", "", "", ""], ["pecan", "thing", "ˈpikæn", "", ""],
        ["pecan", "word", "ˈpikæn, ˈpikæn", "", ""], ["pecan", "word", "ˈpikæn", "ˈpikæn", ""],
        ["pecan", "word", "ˈpikæn", "", "piˈkɑn"], ["pecan", "word"],
        ["pecan", "word", "ˈpikæn, pikan", "pikan", ""],
    ])
    internal func `REQ-MRG-18 a row that is not as the format says fails`(row: [String]) {
        #expect(throws: PipelineError.self) {
            try MainSounds.read(Self.table([row]), file: "t")
        }
    }

    @Test
    internal func `REQ-MRG-18 the repository's table can be read`() throws {
        #expect(throws: Never.self) { try MainSounds.read(root: Self.repository) }
    }

    @Test
    internal func `REQ-MRG-18 a row that names no entry, or a text without a header, fails`() throws
    {
        let pecan = try MergeFixture.word("wiktionary", "pecan", ["ˈpikæn"])
        #expect(
            throws: PipelineError.invalidRecord(
                file: "t", line: 2, reason: "0 entries have its sounds")
        ) {
            try Self.sounds([pecan], ["pecan", "word", "piˈkɑn", "", ""])
        }
        #expect(throws: PipelineError.self) { try MainSounds.read("pecan", file: "t") }
        #expect(throws: PipelineError.missingInput(PipelineConstants.mainSoundsPath)) {
            try MainSounds.read(root: TemporaryRoot().url)
        }
    }
}
