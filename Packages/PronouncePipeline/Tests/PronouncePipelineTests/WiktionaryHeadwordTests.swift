import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of which entries of the Wiktionary extract are headwords the dictionary may lack
/// (REQ-GEN-1, D-446, D-461).
internal struct WiktionaryHeadwordTests {
    /// A line of the extract, as it writes an English entry.
    ///
    /// - Parameters:
    ///   - word: The headword.
    ///   - part: The part of speech.
    ///   - senses: The tags of each sense.
    /// - Returns: The line.
    private static func line(_ word: String, _ part: String, _ senses: [[String]]) -> String {
        let written = senses.map { tags in
            "{\"tags\": [" + tags.map { "\"\($0)\"" }.joined(separator: ", ") + "]}"
        }
        return #"{"senses": [\#(written.joined(separator: ", "))], "pos": "\#(part)", "#
            + #""word": "\#(word)", "lang": "English", "lang_code": "en"}"#
    }

    /// Reads the line that a frequent word gives.
    ///
    /// - Parameters:
    ///   - word: The word, as the frequency list writes it.
    ///   - lines: The lines of the extract.
    /// - Returns: The missing headword, or nil when no line has one.
    /// - Throws: An error when the extract cannot be made or read.
    private static func missing(_ word: String, in lines: [String]) throws -> MissingHeadword? {
        let root = try TemporaryRoot()
        let text = lines.joined(separator: "\n") + "\n"
        try root.write(TestFiles.gzip(Data(text.utf8), name: nil), to: "extract.gz")
        let url = root.url.appendingPathComponent("extract.gz")
        let key = SpellingKeys.searchKey(word)
        let found = try WiktionaryHeadword.read(
            GzipLineStream(url: url, path: "extract.gz"), keys: [key])
        var candidate = HeadwordCandidate()
        candidate.rank = 1
        candidate.spellings = [word]
        return candidate.line(from: found[key] ?? [])
    }

    @Test(arguments: [
        ("MLB", ["US", "abbreviation", "alt-of", "initialism"]),
        ("EBITA", ["abbreviation", "acronym", "alt-of"]),
        ("yrs", ["abbreviation", "alt-of"]),
        ("3rd", ["abbreviation", "alt-of", "not-comparable"]),
    ])
    internal func `D-461 an initialism or abbreviation is a headword`(
        word: String, tags: [String]
    ) throws {
        let found = try Self.missing(word, in: [Self.line(word, "noun", [tags])])
        #expect(found?.spelling == word)
        #expect(found?.isSound == false)
    }

    @Test(arguments: [
        ["abbreviation", "alt-of", "clipping"], ["abbreviation", "alt-of", "ellipsis"],
        ["abbreviation", "alt-of", "contraction"], ["abbreviation", "alt-of", "misspelling"],
        ["abbreviation", "form-of", "plural"], ["alt-of", "alternative"], ["form-of", "plural"],
    ])
    internal func `D-461 another shortening or a mere form is no headword`(tags: [String]) throws {
        #expect(try Self.missing("blarg", in: [Self.line("blarg", "noun", [tags])]) == nil)
    }

    @Test
    internal func `D-461 only an interjection without a vowel letter is a sound`() throws {
        let initialism = ["abbreviation", "alt-of", "initialism"]
        // An initialism of the same spelling does not make the interjection a word.
        let shh = [
            Self.line("shh", "noun", [initialism]), Self.line("shh", "intj", [[]]),
            Self.line("SHH", "noun", [initialism]),
        ]
        #expect(try Self.missing("shh", in: shh)?.isSound == true)
        // An interjection that is only another spelling is a sound beside its noun too.
        let pffft = [Self.line("pffft", "intj", [["alt-of"]]), Self.line("pffft", "noun", [[]])]
        #expect(try Self.missing("pffft", in: pffft)?.isSound == true)
        for (word, part, tags) in [
            ("brb", "intj", initialism), ("mp3", "noun", []), ("oops", "intj", []),
        ] {
            #expect(
                try Self.missing(word, in: [Self.line(word, part, [tags])])?.isSound == false)
        }
    }
}
