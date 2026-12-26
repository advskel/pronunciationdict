import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the source manifest (REQ-SRC-1, D-97, D-212).
internal struct ManifestTests {
    /// The repository's folder, found from this file's place in it.
    private static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// A manifest with one source and one file, with parts that a test may change.
    ///
    /// - Parameters:
    ///   - date: The date.
    ///   - name: The file's name.
    ///   - hash: The file's SHA-256.
    ///   - twice: Whether the source appears twice.
    ///   - files: The files' JSON in place of the one file.
    ///   - code: The source's code.
    ///   - address: The file's download address.
    /// - Returns: The manifest's bytes.
    private static func manifest(
        date: String = "2026-12-13",
        name: String = "f.txt",
        hash: String = String(repeating: "a", count: 64),
        twice: Bool = false,
        files: String? = nil,
        code: String = "cmudict",
        address: String = "https://example.org/f.txt"
    ) -> Data {
        let file = #"{"name": "\#(name)", "url": "\#(address)", "sha256": "\#(hash)"}"#
        let source =
            #"{"code": "\#(code)", "name": "CMUdict", "url": "u", "version": "v", "#
            + #""license": "l", "credit": "c", "files": [\#(files ?? file)]}"#
        let sources = twice ? "\(source), \(source)" : source
        return Data(#"{"date": "\#(date)", "sources": [\#(sources)]}"#.utf8)
    }

    @Test
    internal func `REQ-SRC-1 the repository's manifest lists every source with its date`()
        throws
    {
        let manifest = try Manifest.read(root: Self.repository)
        #expect(
            manifest.sources.map(\.code) == [
                "override", "wikipedia", "sayhow", "voa", "misaki_gold", "misaki_silver",
                "wiktionary", "amepd",
                "cmudict", "moby", "wikidata", "generated", "pinyin", "census_last_names",
                "census_first_names", "word_frequency", "us_places", "drugs_at_fda",
                "wikidata_brands", "wikidata_brand_facts", "wikidata_us_features", "wikidata_food",
                "wikidata_fiction", "wikidata_names", "wikidata_people", "wikidata_known",
                "wikidata_everyone", "jmnedict", "openalex", "wikidata_universes",
                "wikidata_pokemon", "mtgjson_types", "wikipedia_evidence", "test_surnames",
                "test_given_names",
                "test_cities",
            ])
        #expect(manifest.date.count == "YYYY-MM-DD".count)
        #expect(manifest.sources.allSatisfy { !$0.license.isEmpty && !$0.credit.isEmpty })
        #expect(manifest.sources.allSatisfy { $0.url.hasPrefix("https://") && !$0.version.isEmpty })
        // D-183: the override list has no files, and its version is the date it last changed,
        // which moved the manifest's date too, so it is never later than the manifest's.
        let override = try #require(manifest.sources.first)
        #expect(override.files.isEmpty)
        #expect(override.version.count == manifest.date.count && override.version <= manifest.date)
    }

    @Test
    internal func `D-97 the manifest's date must be a real YYYY-MM-DD date`() {
        #expect(throws: Never.self) { try Manifest.read(Self.manifest()) }
        for date in ["2026-13-01", "2026-02-30", "13 December 2026", "2026-1-5"] {
            #expect(throws: PipelineError.self) { try Manifest.read(Self.manifest(date: date)) }
        }
    }

    @Test
    internal func `REQ-SRC-1 a hash, a file name, or a code that breaks the rules is refused`() {
        let bad = [
            Self.manifest(hash: "abc"), Self.manifest(hash: String(repeating: "A", count: 64)),
            Self.manifest(name: "../x"), Self.manifest(name: ".hidden"), Self.manifest(name: ""),
            Self.manifest(twice: true), Data("[]".utf8),
        ]
        for data in bad {
            #expect(throws: PipelineError.self) { try Manifest.read(data) }
        }
    }

    @Test
    internal func `D-117 a source kept in git lists no file`() throws {
        let manifest = try Manifest.read(Self.manifest(files: ""))
        #expect(manifest.sources.first?.files.isEmpty == true)
    }

    @Test
    internal func `REQ-PIPE-3 an unknown source is named with the sources there are`() throws {
        let manifest = try Manifest.read(Self.manifest())
        #expect(throws: PipelineError.unknownSource(code: "moby", known: ["cmudict"])) {
            try manifest.source("moby")
        }
        #expect(try manifest.source("cmudict").name == "CMUdict")
    }

    @Test
    internal func `REQ-PIPE-3 a missing manifest says so`() throws {
        let root = try TemporaryRoot()
        #expect(throws: PipelineError.missingInput("data/sources.json")) {
            try Manifest.read(root: root.url)
        }
    }

    @Test
    internal func `REQ-SRC-1 a code that is not a plain folder name is refused (R1-39)`() {
        #expect(throws: Never.self) { try Manifest.read(Self.manifest(code: "census_last_names")) }
        for code in ["", "../x", "a/b", ".hidden", "CMUdict", "cmu dict", "x\\y"] {
            #expect(throws: PipelineError.self) { try Manifest.read(Self.manifest(code: code)) }
        }
    }

    @Test
    internal func `REQ-SEC-5 a download address that is not HTTPS is refused (R1-39)`() {
        let refused = [
            "u", "http://example.org/f.txt", "file:///etc/passwd", "https://",
            "ftp://example.org/f",
        ]
        for address in refused {
            #expect(throws: PipelineError.badManifest("f.txt is not downloaded over HTTPS")) {
                try Manifest.read(Self.manifest(address: address))
            }
        }
    }

    @Test
    internal func `D-212 the data version is the date, or the date and its revision`() throws {
        let revised = { (revision: String) in
            let text = String(bytes: Self.manifest(), encoding: .utf8) ?? ""
            return Data(
                text.replacingOccurrences(
                    of: #""date": "2026-12-13""#,
                    with: #""date": "2026-12-13", "revision": "#
                        + revision
                ).utf8)
        }
        // The first change of a day has no revision.
        let first = try Manifest.read(Self.manifest())
        #expect(first.revision == nil && first.dataVersion == "2026-12-13")
        let second = try Manifest.read(revised("2"))
        #expect(second.revision == 2 && second.dataVersion == "2026-12-13.2")
        #expect(try Manifest.read(revised("17")).dataVersion == "2026-12-13.17")
        for revision in ["1", "0", "-2"] {
            #expect {
                try Manifest.read(revised(revision))
            } throws: { error in
                (error as? PipelineError)?.description.contains("is not 2 or more") == true
            }
        }
        // A revision is a whole number.
        for revision in [#""2""#, "2.5", "true"] {
            #expect(throws: PipelineError.self) { try Manifest.read(revised(revision)) }
        }
        // The repository's own: the date, then the revision when it has one.
        let manifest = try Manifest.read(root: Self.repository)
        #expect(manifest.dataVersion.hasPrefix(manifest.date))
        #expect(manifest.dataVersion == manifest.date || manifest.revision != nil)
    }
}
