import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the word frequency list and its readers: gzip and MessagePack (D-115).
internal struct WordFrequencyListTests {
    /// The first words of wordfreq's real list, in its buckets, with an apostrophe word that
    /// folds like another, a number, and a symbol.
    private static let buckets = [["the"], ["to", "and"], ["00", "its", "it's"], ["café", "♪"]]

    @Test
    internal func `D-115 wordfreq's list is read in its own order`() throws {
        let file = TestFiles.gzip(TestFiles.wordfreq(Self.buckets), name: "large_en.msgpack")
        let list = try WordFrequencyList.read(file, file: "large_en.msgpack.gz")
        #expect(list.words == ["the", "to", "and", "00", "its", "it's", "café", "♪"])
        #expect(list.ranked.map(\.rank) == Array(1...8))
        // P-MRG-4: how rare each is, in centibels, is the place of its bucket.
        #expect(list.rarities == [0, 1, 1, 2, 2, 2, 3, 3])
    }

    @Test
    internal func `D-115 a key takes the best rank of the words that fold to it`() {
        let list = WordFrequencyList(words: ["the", "it's", "its", "café", "cafe", "♪"])
        let ranks = list.ranks
        #expect(ranks["its"] == 2)
        #expect(ranks["cafe"] == 4)
        #expect(ranks["the"] == 1)
        #expect(ranks.count == 3)
        #expect(Popularity.figure(rank: ranks["its"] ?? 0) == 242)
    }

    @Test
    internal func `D-116 the report's word lists keep plain words only`() {
        let list = WordFrequencyList(
            words: ["the", "00", "it's", "café", "'tis", "rock'n'roll", "e-mail", "o'", "and"])
        #expect(list.testWords(10) == ["the", "it's", "rock'n'roll", "and"])
        #expect(list.testWords(2) == ["the", "it's"])
    }

    @Test
    internal func `REQ-PIPE-3 a file that is not wordfreq's is refused`() {
        let refused = [
            Data("plain".utf8),
            TestFiles.gzip(Data([0xc1]), name: nil),
            TestFiles.gzip(Data([0x91, 0x80]), name: nil),
            TestFiles.gzip(
                Data([0x92, 0x81] + TestFiles.pack("format") + TestFiles.pack("cB") + [0x01]),
                name: nil),
            TestFiles.gzip(
                Data(
                    [0x92, 0x81] + TestFiles.pack("format") + TestFiles.pack("cB") + [0x91, 0x01]),
                name: nil),
        ]
        for data in refused {
            #expect(throws: PipelineError.self) { try WordFrequencyList.read(data, file: "f") }
        }
    }

    @Test
    internal func `D-115 gzip headers with optional fields are read`() {
        let payload = Data("hello hello hello".utf8)
        #expect(GzipFile.inflate(TestFiles.gzip(payload, name: nil)) == payload)
        #expect(GzipFile.inflate(TestFiles.gzip(payload, name: "x.txt")) == payload)
        var extra = [UInt8](TestFiles.gzip(payload, name: nil))
        extra[3] = 0x04 | 0x10 | 0x02
        extra.insert(contentsOf: [2, 0, 9, 9] + Array("note".utf8) + [0] + [7, 7], at: 10)
        #expect(GzipFile.inflate(Data(extra)) == payload)
        #expect(
            GzipFile.inflate(Data([0x1f, 0x8b, 0x08, 0x08] + Array(repeating: 1, count: 16))) == nil
        )
        #expect(
            GzipFile.inflate(Data([0x1f, 0x8b, 0x08, 0x04] + Array(repeating: 0xff, count: 16)))
                == nil)
        #expect(GzipFile.inflate(Data([0x1f, 0x8b])) == nil)
    }

    @Test
    internal func `D-115 MessagePack's supported types are read and others refused`() throws {
        let values: [([UInt8], MessagePackValue)] = [
            ([0x05], .integer(5)),
            ([0xcc, 0xff], .integer(255)),
            ([0xcd, 0x01, 0x00], .integer(256)),
            ([0xce, 0, 1, 0, 0], .integer(65_536)),
            ([0xda, 0, 1, 0x61], .string("a")),
            ([0xdb, 0, 0, 0, 1, 0x61], .string("a")),
            ([0xdd, 0, 0, 0, 1, 0x01], .array([.integer(1)])),
            ([0xde, 0, 1, 0xa1, 0x6b, 0x02], .map(["k": .integer(2)])),
        ]
        for (bytes, value) in values {
            #expect(try MessagePackReader.read(bytes) == value)
        }
        let refused: [([UInt8], MessagePackError)] = [
            ([0xc0], .unsupported(0xc0)), ([0xa2, 0x61], .truncated), ([0xa1, 0xff], .badText),
            ([0x81, 0x01, 0x01], .badKey), ([0x01, 0x02], .trailingBytes),
            ([0xcd, 0x01], .truncated),
        ]
        for (bytes, error) in refused {
            #expect(throws: error) { try MessagePackReader.read(bytes) }
            #expect(!error.description.isEmpty)
        }
    }

    @Test
    internal func `D-119 a fixture's ranked list is read and a bad line refused`() throws {
        let entries = try RankedListFile.read("SMITH\t1\nKOCH\t2000\n", file: "f.tsv")
        #expect(entries.map(\.name) == ["SMITH", "KOCH"])
        #expect(entries.map(\.rank) == [1, 2_000])
        for bad in ["SMITH 1\n", "SMITH\t0\n", "\t3\n", "A\t1\tB\n"] {
            #expect(throws: PipelineError.self) { try RankedListFile.read(bad, file: "f.tsv") }
        }
    }

    @Test
    internal func `D-119 a ranked list's error names the right line after a blank one (R1-21)`() {
        let text = "SMITH\t1\r\n\r\nKOCH\t2\n\nLEE\tx\n"
        #expect(
            throws: PipelineError.unreadableFile(
                file: "f.tsv", reason: "line 5 is not a spelling, a tab, and a rank")
        ) {
            try RankedListFile.read(text, file: "f.tsv")
        }
        let entries = try? RankedListFile.read("SMITH\t1\r\n\r\nKOCH\t2\r\n", file: "f.tsv")
        #expect(entries?.map(\.name) == ["SMITH", "KOCH"])
    }

    @Test
    internal func `D-115 wordfreq's list is read from a file cut from the real one (R1-35)`() throws
    {
        let list = try WordFrequencyList.read(
            Fixture.data("large_en.msgpack.gz"), file: "large_en.msgpack.gz")
        #expect(
            list.words == [
                "the", "to", "and", "of", "a", "in", "i", "is", "for", "that", "you", "it",
            ])
        #expect(list.ranks["for"] == 9)
    }

    @Test
    internal func `REQ-PIPE-3 MessagePack nested too deeply is refused (R1-36)`() throws {
        let deep = [UInt8](repeating: 0x91, count: 200_000) + [0x00]
        #expect(throws: MessagePackError.tooDeep) { try MessagePackReader.read(deep) }
        let fine = [UInt8](repeating: 0x91, count: 32) + [0x00]
        #expect(throws: Never.self) { try MessagePackReader.read(fine) }
        // A map of one pair whose key is "k" and whose value is the next map, 40 deep.
        let level: [UInt8] = [0x81, 0xa1, 0x6b]
        let map = Array([[UInt8]](repeating: level, count: 40).joined()) + [0x00]
        #expect(throws: MessagePackError.tooDeep) { try MessagePackReader.read(map) }
        #expect(MessagePackError.tooDeep.description.contains("too deeply"))
    }
}
