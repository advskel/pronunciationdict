import Testing

@testable import PronounceKit

/// Tests of folding a spelling into its keys (`03` §1).
internal struct SpellingKeysTests {
    /// The folding table of `03` §7.
    private static let table: [FoldingVector] = [
        FoldingVector("Einspänner", "einspanner", "einspaenner", "einspanner"),
        FoldingVector("O’Brien", "obrien", nil, "o'brien"),
        FoldingVector("Wilkes-Barre", "wilkesbarre", nil, "wilkes barre"),
        FoldingVector("St. Louis", "stlouis", nil, "st. louis"),
        FoldingVector("-able", "able", nil, "-able"),
        FoldingVector("we're", "were", nil, "we're"),
        FoldingVector("Łódź", "lodz", nil, "lodz"),
        FoldingVector("Kauaʻi", "kauai", nil, "kaua'i"),
        FoldingVector("Geʽez", "geez", nil, "ge'ez"),
    ]

    /// The apostrophes of P-KEY-2, written out from `00` and not read from the constants (R1-61).
    private static let apostrophes = [
        "'", "\u{2019}", "\u{2018}", "\u{02BC}", "`", "\u{00B4}", "\u{02BB}", "\u{02BE}",
        "\u{02BF}", "\u{02BD}",
    ]

    /// The hyphens of P-KEY-5, written out from `00` and not read from the constants (R1-61).
    internal static let hyphens = [
        "-", "\u{2010}", "\u{2011}", "\u{2012}", "\u{2013}", "\u{2014}", "\u{2015}", "\u{2212}",
    ]

    /// The code points of every Unicode space character (P-KEY-5): the 25 with the White_Space
    /// property.
    private static let spaceCodePoints: [UInt32] =
        [0x0009, 0x000A, 0x000B, 0x000C, 0x000D, 0x0020, 0x0085, 0x00A0, 0x1680]
        + Array(0x2000...0x200A) + [0x2028, 0x2029, 0x202F, 0x205F, 0x3000]

    /// Every Unicode space character (P-KEY-5), each as a string.
    private static let spaces: [String] = spaceCodePoints.compactMap { value in
        Unicode.Scalar(value).map { String($0) }
    }

    /// The code points of a string, so that a key is compared exactly: Swift's `==` calls
    /// strings in different normal forms equal.
    ///
    /// - Parameter text: A string.
    /// - Returns: Its Unicode scalars' values.
    private static func codePoints(_ text: String) -> [UInt32] {
        text.unicodeScalars.map(\.value)
    }

    @Test(arguments: table)
    internal func `REQ-KEY-1 the folding table of 03 section 7`(_ row: FoldingVector) {
        #expect(SpellingKeys.searchKey(row.spelling) == row.searchKey)
        #expect(SpellingKeys.alternateKey(row.spelling) == row.alternateKey)
        #expect(SpellingKeys.mergeKey(row.spelling) == row.mergeKey)
    }

    @Test
    internal func `REQ-KEY-1 the search key keeps only letters and digits, folded`() {
        #expect(SpellingKeys.searchKey("Café-Au-Lait #2!") == "cafeaulait2")
        #expect(SpellingKeys.searchKey("ﬁve") == "five")
        #expect(SpellingKeys.searchKey("Peabody (MA)") == "peabodyma")
        #expect(SpellingKeys.searchKey("Ⅻ") == "xii")
    }

    @Test
    internal func `REQ-KEY-1 the apostrophes and periods of P-KEY-2 are deleted`() {
        #expect(Self.apostrophes.count == 10)
        for apostrophe in Self.apostrophes {
            #expect(SpellingKeys.searchKey("O\(apostrophe)Neil") == "oneil", "\(apostrophe)")
        }
        // ʼ is a letter to Unicode, so only step 5 removes it.
        #expect(SpellingKeys.searchKey("Kaʼu.St") == "kaust")
    }

    @Test
    internal func `REQ-KEY-1 combining marks of every kind are removed (R1-61)`() {
        // A nonspacing mark, a spacing mark (a Devanagari vowel sign), and an enclosing mark.
        #expect(Self.codePoints(SpellingKeys.searchKey("e\u{0301}")) == [0x65])
        #expect(Self.codePoints(SpellingKeys.searchKey("\u{0915}\u{093E}")) == [0x0915])
        #expect(Self.codePoints(SpellingKeys.mergeKey("\u{0915}\u{093E}")) == [0x0915])
        #expect(Self.codePoints(SpellingKeys.mergeKey("a\u{20DD}b")) == [0x61, 0x62])
    }

    @Test
    internal func `REQ-KEY-1 a letter of P-KEY-1 that carries a mark is replaced (R1-57)`() {
        // After NFKD, ǿ is ø and an accent: the letter is replaced, then the mark removed.
        let pairs = [
            ("Brǿndby", "brondby"), ("Brøndby", "brondby"), ("Ǽsir", "aesir"),
            ("Ǣlfric", "aelfric"), ("ǣ", "ae"), ("Ǿ", "o"), ("ł\u{0323}ódź", "lodz"),
            ("ß\u{0308}", "ss"), ("œ\u{0303}", "oe"), ("Đ\u{0323}", "d"), ("ð\u{0331}", "d"),
            ("Þ\u{0301}", "th"), ("ı\u{0307}", "i"),
        ]
        for (spelling, key) in pairs {
            #expect(Self.codePoints(SpellingKeys.searchKey(spelling)) == Self.codePoints(key))
            #expect(Self.codePoints(SpellingKeys.mergeKey(spelling)) == Self.codePoints(key))
            // A key is a fixed point: folding it again changes nothing.
            #expect(SpellingKeys.searchKey(SpellingKeys.searchKey(spelling)) == key)
        }
    }

    @Test
    internal func `REQ-KEY-1 a character beside a letter cannot keep or delete it (R1-57)`() {
        // A joiner, a non-joiner, and an emoji modifier join the letter before them, and are
        // neither letters nor digits.
        for invisible in ["\u{200C}", "\u{200D}", "\u{1F3FD}", "\u{00AD}", "\u{200B}"] {
            let key = SpellingKeys.searchKey("Pea\(invisible)body")
            #expect(
                Self.codePoints(key) == Self.codePoints("peabody"), "\(invisible.unicodeScalars)")
        }
        // An Arabic number sign joins the letter after it, which stays.
        #expect(Self.codePoints(SpellingKeys.searchKey("x\u{0600}y")) == [0x78, 0x79])
        #expect(SpellingKeys.tokens("Pea\u{200D}body, MA") == ["peabody", "ma"])
    }

    @Test
    internal func `D-72 the letters of P-KEY-1 are replaced in either case`() {
        let pairs = [
            ("ß", "ss"), ("ẞ", "ss"), ("Æsop", "aesop"), ("æ", "ae"), ("Œuvre", "oeuvre"),
            ("œ", "oe"), ("Øresund", "oresund"), ("ø", "o"), ("Đorđe", "dorde"), ("Ðór", "dor"),
            ("ð", "d"), ("Þór", "thor"), ("þ", "th"), ("Łukasz", "lukasz"), ("ł", "l"),
            ("Kırıkkale", "kirikkale"),
        ]
        for (spelling, key) in pairs {
            #expect(SpellingKeys.searchKey(spelling) == key)
        }
        #expect(SpellingKeys.mergeKey("ÞINGVELLIR") == "thingvellir")
    }

    @Test
    internal func `REQ-KEY-2 a spelling with no letter or digit has an empty search key`() {
        #expect(SpellingKeys.searchKey("").isEmpty)
        #expect(SpellingKeys.searchKey("&").isEmpty)
        #expect(SpellingKeys.searchKey("—’.").isEmpty)
    }

    @Test
    internal func `REQ-KEY-3 the alternate key exists only with a, o, or u umlaut`() {
        #expect(SpellingKeys.alternateKey("Peabody") == nil)
        #expect(SpellingKeys.alternateKey("Müller") == "mueller")
        #expect(SpellingKeys.alternateKey("Mo\u{0308}bius") == "moebius")
        #expect(SpellingKeys.alternateKey("Noël") == nil)
    }

    @Test
    internal func `D-72 the alternate key takes capital umlauts too`() {
        #expect(SpellingKeys.alternateKey("Österreich") == "oesterreich")
        #expect(SpellingKeys.alternateKey("ÄÜ") == "aeue")
    }

    @Test
    internal func `REQ-KEY-4 the merge key keeps punctuation and trims spaces`() {
        #expect(SpellingKeys.mergeKey("  Winston-Salem  ") == "winston salem")
        #expect(SpellingKeys.mergeKey("Rock & Roll") == "rock & roll")
        #expect(SpellingKeys.mergeKey("we're") != SpellingKeys.mergeKey("were"))
        #expect(SpellingKeys.mergeKey("José") == SpellingKeys.mergeKey("Jose"))
        #expect(SpellingKeys.mergeKey("-ing") == "-ing")
    }

    @Test
    internal func `D-146 a hyphen that starts or ends the spelling stays in the merge key`() {
        #expect(SpellingKeys.mergeKey("-able") == "-able")
        #expect(SpellingKeys.mergeKey("pre-") == "pre-")
        #expect(SpellingKeys.mergeKey("-ise-") == "-ise-")
        #expect(SpellingKeys.mergeKey("-able") != SpellingKeys.mergeKey("able"))
        // Spaces at either end are trimmed first, and any hyphen of P-KEY-5 is written `-`.
        #expect(SpellingKeys.mergeKey("  -able  ") == "-able")
        #expect(SpellingKeys.mergeKey("\u{2013}Able") == "-able")
        #expect(SpellingKeys.mergeKey("pre\u{2010} ") == "pre-")
        #expect(SpellingKeys.mergeKey("- able") == "-able")
        #expect(SpellingKeys.mergeKey("--able") == "-able")
        #expect(SpellingKeys.mergeKey("-") == "-")
        #expect(SpellingKeys.mergeKey("   ").isEmpty)
        // Inner runs are still one space.
        #expect(SpellingKeys.mergeKey("-self- -made-") == "-self made-")
        // The search key drops them as before.
        #expect(SpellingKeys.searchKey("-able") == "able")
    }

    @Test
    internal func `D-72 every apostrophe becomes one before the merge key's first step`() {
        for apostrophe in Self.apostrophes {
            #expect(SpellingKeys.mergeKey("O\(apostrophe)Brien") == "o'brien", "\(apostrophe)")
        }
    }

    @Test
    internal func `REQ-KEY-4 an apostrophe that carries a mark is written plain (R1-57)`() {
        for apostrophe in Self.apostrophes {
            let key = SpellingKeys.mergeKey("O\(apostrophe)\u{0301}Brien")
            #expect(Self.codePoints(key) == Self.codePoints("o'brien"), "\(apostrophe)")
        }
    }

    @Test
    internal func `REQ-KEY-4 plain apostrophes are the merge key's first step (R1-2)`() {
        for apostrophe in Self.apostrophes {
            let plain = SpellingKeys.plainApostrophes("O\(apostrophe)Neal’s")
            #expect(Self.codePoints(plain) == Self.codePoints("O'Neal's"), "\(apostrophe)")
        }
        // Nothing else changes: capitals, accents, and periods stay; the ʻokina is an apostrophe
        // (D-164).
        #expect(SpellingKeys.plainApostrophes("Dvořák Jr. Hawaiʻi") == "Dvořák Jr. Hawai'i")
        #expect(SpellingKeys.plainApostrophes("").isEmpty)
    }

    @Test
    internal func `P-KEY-2 a character is known as an apostrophe or as the period (R1-2)`() {
        for apostrophe in Self.apostrophes {
            #expect(SpellingKeys.isApostrophe(Character(apostrophe)), "\(apostrophe)")
            #expect(!SpellingKeys.isPeriod(Character(apostrophe)))
        }
        #expect(SpellingKeys.isPeriod("."))
        #expect(!SpellingKeys.isApostrophe("."))
        // A mark on the character does not hide it.
        #expect(SpellingKeys.isApostrophe("\u{2019}\u{0301}"))
        #expect(SpellingKeys.isPeriod(".\u{0301}"))
        for other: Character in ["a", "-", ",", "\u{02B9}", "\u{2032}", "\"", "·"] {
            #expect(!SpellingKeys.isApostrophe(other) && !SpellingKeys.isPeriod(other), "\(other)")
        }
    }

    @Test
    internal func `D-213 ʾ ʿ and ʽ are folded away as the ʻokina is`() {
        #expect(SpellingKeys.searchKey("Geʽez") == "geez")
        #expect(SpellingKeys.searchKey("Aqabaʾ") == "aqaba")
        #expect(SpellingKeys.searchKey("ʿAyn") == "ayn")
        #expect(SpellingKeys.mergeKey("Aqabaʾ") == "aqaba'")
    }

    @Test
    internal func `D-73 Unicode spaces and the hyphens of P-KEY-5 join the merge key alike`() {
        let spellings = [
            "Wilkes-Barre", "Wilkes–Barre", "Wilkes—Barre", "Wilkes\u{2010}Barre",
            "Wilkes\u{2011}Barre", "Wilkes−Barre", "Wilkes \u{00A0}Barre", "Wilkes\tBarre",
            "Wilkes - Barre",
        ]
        for spelling in spellings {
            #expect(SpellingKeys.mergeKey(spelling) == "wilkes barre")
        }
    }

    @Test
    internal func `P-KEY-5 each hyphen parts a merge key and a query's tokens (R1-61)`() {
        #expect(Self.hyphens.count == 8)
        for hyphen in Self.hyphens {
            let spelling = "Wilkes\(hyphen)Barre"
            #expect(SpellingKeys.mergeKey(spelling) == "wilkes barre", "\(hyphen)")
            #expect(SpellingKeys.tokens(spelling) == ["wilkes", "barre"], "\(hyphen)")
            #expect(SpellingKeys.fullTextWords(spelling) == ["wilkes", "barre"], "\(hyphen)")
        }
    }

    @Test
    internal func `P-KEY-5 every Unicode space parts a merge key and a query's tokens (R1-61)`() {
        #expect(Self.spaces.count == 25)
        for space in Self.spaces {
            let spelling = "Wilkes\(space)Barre"
            let name = "\(Self.codePoints(space))"
            #expect(SpellingKeys.mergeKey(spelling) == "wilkes barre", "\(name)")
            #expect(SpellingKeys.tokens(spelling) == ["wilkes", "barre"], "\(name)")
        }
        // A zero-width space is not a space character.
        #expect(SpellingKeys.tokens("Wilkes\u{200B}Barre") == ["wilkesbarre"])
    }

    @Test
    internal func `REQ-KEY-5 a query splits at spaces, commas, hyphens, and slashes`() {
        #expect(SpellingKeys.tokens("Peabody, MA") == ["peabody", "ma"])
        #expect(SpellingKeys.tokens("Wilkes-Barre/Scranton") == ["wilkes", "barre", "scranton"])
        #expect(SpellingKeys.tokens("St. Louis") == ["st", "louis"])
        #expect(SpellingKeys.tokens("O’Brien") == ["obrien"])
    }

    @Test
    internal func `REQ-KEY-5 a comma or a slash alone parts two words (R1-61)`() {
        #expect(SpellingKeys.tokens("Peabody,MA") == ["peabody", "ma"])
        #expect(SpellingKeys.tokens("Wilkes/Barre") == ["wilkes", "barre"])
        #expect(SpellingKeys.fullTextWords("Łódź,Poland") == ["lodz", "poland"])
        // Nothing else parts words: a period, an apostrophe, and an ampersand do not.
        #expect(SpellingKeys.tokens("a.b'c&d") == ["abcd"])
    }

    @Test
    internal func `D-73 a word that folds to nothing is dropped from the tokens`() {
        #expect(SpellingKeys.tokens("Rock & Roll") == ["rock", "roll"])
        #expect(SpellingKeys.tokens("Wilkes–Barre\u{00A0}— PA") == ["wilkes", "barre", "pa"])
        #expect(SpellingKeys.tokens(" , / - ").isEmpty)
    }

    @Test
    internal func `D-90 full-text words are the tokens, with the alternate key after its word`() {
        #expect(SpellingKeys.fullTextWords("Łódź, Poland") == ["lodz", "poland"])
        #expect(SpellingKeys.fullTextWords("Martha's Vineyard") == ["marthas", "vineyard"])
        #expect(
            SpellingKeys.fullTextWords("Düsseldorf, Germany") == [
                "dusseldorf", "duesseldorf", "germany",
            ])
        #expect(SpellingKeys.fullTextWords("Jean-Luc / ''") == ["jean", "luc"])
        #expect(SpellingKeys.fullTextWords("").isEmpty)
    }

    @Test
    internal func `REQ-FLOW-4 spellings that differ only in case are the same`() {
        #expect(SpellingKeys.sameIgnoringCase("Peabody", "peabody"))
        #expect(SpellingKeys.sameIgnoringCase("ŁÓDŹ", "Łódź"))
        #expect(!SpellingKeys.sameIgnoringCase("Lodz", "Łódź"))
        #expect(!SpellingKeys.sameIgnoringCase("al's", "Als"))
        #expect(!SpellingKeys.sameIgnoringCase("New York", "new-york"))
    }
}
