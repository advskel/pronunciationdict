import Testing

@testable import PronounceKit

/// Tests of the words of a query as a name is built from them: initials typed without spaces, and
/// which word beside a name may be a name (REQ-WF-5, P-WF-7, D-517, D-521).
internal struct NameWordTests {
    /// The popularities at and around P-WF-7's 110.
    private static let popularities: [Int?] = [nil, 1, 64, 109, 110, 111, 255]

    /// A `name` entry, spelled *Gal*, whose sound comes from some sources.
    ///
    /// - Parameter sources: The source codes of its one American pronunciation.
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func name(from sources: [String]) throws -> Entry {
        try Entry(
            spelling: "Gal",
            kind: .name,
            pronunciations: [
                try Pronunciation(
                    ipa: "ɡɑl",
                    language: .americanEnglish,
                    label: .common,
                    sources: sources.map(SourceCode.init(rawValue:)),
                    confidence: 0.9
                )
            ]
        )
    }

    @Test(arguments: [
        ("C.S.", ["C", "S"]), ("J.R.R.", ["J", "R", "R"]), ("c.s.", ["c", "s"]),
        ("B.B.", ["B", "B"]), ("C.S", ["C", "S"]), ("Ç.É.", ["Ç", "É"]),
        // The last period is not needed: the letters are what counts.
        ("U.S.A", ["U", "S", "A"]), ("U.S.A.", ["U", "S", "A"]),
    ])
    internal func `D-521 initials typed without spaces are each a word`(
        text: String, letters: [String]
    ) {
        #expect(NameWord(text: text).initials.map(\.text) == letters)
    }

    @Test(arguments: [
        // An abbreviation of more than one letter, and one letter alone.
        "St.", "Mr.", "Jr.", "Dr.", "A.", "C", "a", "Lewis",
        // A letter and a word, digits, and nothing.
        "C.S.Lewis", "J.Smith", "1.2.", "A.1.", "3D", "", ".", "..", "C-S",
    ])
    internal func `D-521 a word that is no letters with periods has no initials`(text: String) {
        #expect(NameWord(text: text).initials.isEmpty)
    }

    @Test
    internal func `D-521 the comma and the hyphen after initials stand after the last letter`() {
        let both = NameWord(text: "J.R.R.", isBeforeBreak: true, isBeforeHyphen: true).initials
        #expect(both.map(\.isBeforeBreak) == [false, false, true])
        #expect(both.map(\.isBeforeHyphen) == [false, false, true])
        let neither = NameWord(text: "J.R.R.").initials
        #expect(neither.map(\.isBeforeBreak) == [false, false, false])
        #expect(neither.map(\.isBeforeHyphen) == [false, false, false])
        let comma = NameWord(text: "C.S.", isBeforeBreak: true).initials
        #expect(comma.map(\.isBeforeBreak) == [false, true])
        #expect(comma.map(\.isBeforeHyphen) == [false, false])
        // Typed in a query, the words keep what they were.
        #expect(
            NameWord.words(of: "C.S. Lewis").flatMap(\.initials)
                == [NameWord(text: "C"), NameWord(text: "S")])
    }

    @Test
    internal func `P-WF-7 a function word is never a name beside a name`() throws {
        for sources in [["cmudict"], ["generated"], ["generated", "cmudict"], ["pinyin"]] {
            let name = try Self.name(from: sources)
            for word in KitConstants.functionWords {
                for popularity in Self.popularities {
                    #expect(
                        !NameWord.isName(word, as: name, popularity: popularity),
                        "\(word) \(sources) \(String(describing: popularity))")
                }
                #expect(!NameWord.isName(word.uppercased(), as: name, popularity: 1), "\(word)")
            }
        }
        // The words of the examples are among them, and the others are not.
        for word in ["my", "can", "the", "you", "of"] {
            #expect(KitConstants.functionWords.contains(word), "\(word)")
        }
        for word in ["gal", "make", "nice", "grace", "finding", "cousin", "amos"] {
            #expect(!KitConstants.functionWords.contains(word), "\(word)")
        }
    }

    @Test(arguments: [
        (nil, true), (1, true), (64, true), (109, true), (110, false), (111, false), (255, false),
    ])
    internal func `P-WF-7 a name only the AI gives is no name for a word of popularity 110`(
        popularity: Int?, isName: Bool
    ) throws {
        let name = try Self.name(from: ["generated"])
        #expect(NameWord.isName("gal", as: name, popularity: popularity) == isName)
        #expect(NameWord.isName("Gal", as: name, popularity: popularity) == isName)
        #expect(NameWord.isName("GAL", as: name, popularity: popularity) == isName)
    }

    @Test(arguments: [["cmudict"], ["generated", "cmudict"], ["pinyin"], ["generated", "pinyin"]])
    internal func `P-WF-7 a name that a source gives is a name at any popularity`(
        sources: [String]
    ) throws {
        let name = try Self.name(from: sources)
        for popularity in Self.popularities {
            #expect(
                NameWord.isName("gal", as: name, popularity: popularity),
                "\(String(describing: popularity))")
        }
    }
}
