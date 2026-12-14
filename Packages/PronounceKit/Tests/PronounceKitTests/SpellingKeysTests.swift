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
        FoldingVector("we're", "were", nil, "we're"),
        FoldingVector("Łódź", "lodz", nil, "lodz"),
    ]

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
        for apostrophe in KitConstants.apostrophes {
            #expect(SpellingKeys.searchKey("O\(apostrophe)Neil") == "oneil")
        }
        // ʼ is a letter to Unicode, so only step 5 removes it.
        #expect(SpellingKeys.searchKey("Kaʼu.St") == "kaust")
    }

    @Test
    internal func `D-72 the letters of P-KEY-1 are replaced in either case`() {
        let pairs = [
            ("ß", "ss"), ("ẞ", "ss"), ("Æsop", "aesop"), ("æ", "ae"), ("Œuvre", "oeuvre"),
            ("Øresund", "oresund"), ("Đorđe", "dorde"), ("Ðór", "dor"), ("Þór", "thor"),
            ("Łukasz", "lukasz"), ("Kırıkkale", "kirikkale"),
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
        #expect(SpellingKeys.mergeKey("-ing") == "ing")
    }

    @Test
    internal func `D-72 every apostrophe becomes one before the merge key's first step`() {
        for apostrophe in KitConstants.apostrophes {
            #expect(SpellingKeys.mergeKey("O\(apostrophe)Brien") == "o'brien")
        }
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
    internal func `REQ-KEY-5 a query splits at spaces, commas, hyphens, and slashes`() {
        #expect(SpellingKeys.tokens("Peabody, MA") == ["peabody", "ma"])
        #expect(SpellingKeys.tokens("Wilkes-Barre/Scranton") == ["wilkes", "barre", "scranton"])
        #expect(SpellingKeys.tokens("St. Louis") == ["st", "louis"])
        #expect(SpellingKeys.tokens("O’Brien") == ["obrien"])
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
