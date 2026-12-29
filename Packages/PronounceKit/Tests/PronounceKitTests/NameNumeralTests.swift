import Testing

@testable import PronounceKit

/// Tests of a Roman numeral among the words of a query: the rank after a name and the number after
/// any other word (REQ-WF-9, P-WF-5, P-WF-6, D-491, D-511).
internal struct NameNumeralTests {
    /// The numerals of P-WF-5, by their letters, from one to twenty-three.
    private static let numerals = [
        "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV",
        "XV", "XVI", "XVII", "XVIII", "XIX", "XX", "XXI", "XXII", "XXIII",
    ]

    /// The rank each numeral says after a name, as a card writes it, after "the".
    private static let ordinals = [
        "First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth",
        "Tenth", "Eleventh", "Twelfth", "Thirteenth", "Fourteenth", "Fifteenth", "Sixteenth",
        "Seventeenth", "Eighteenth", "Nineteenth", "Twentieth", "Twenty-first", "Twenty-second",
        "Twenty-third",
    ]

    /// The number each numeral says after any other word, as a card writes it.
    private static let cardinals = [
        "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
        "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen",
        "nineteen", "twenty", "twenty-one", "twenty-two", "twenty-three",
    ]

    /// The words of a query as the lookup reads them.
    ///
    /// - Parameter query: The query.
    /// - Returns: Its words.
    private static func words(_ query: String) -> [NameWord] {
        NameWord.words(of: query)
    }

    /// What a query's word is as a rank.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - index: The word's place.
    /// - Returns: The rank, or nil.
    private static func rank(_ query: String, _ index: Int) -> NameNumeral? {
        NameNumeral(at: index, of: words(query))
    }

    /// What a query's word is as a number.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - index: The word's place.
    /// - Returns: The number, or nil.
    private static func number(_ query: String, _ index: Int) -> NameNumeral? {
        NameNumeral(numberAt: index, of: words(query))
    }

    @Test(arguments: [
        ("Henry VIII", 1, "the Eighth", "ði ˈeɪtθ"), ("henry viii", 1, "the Eighth", "ði ˈeɪtθ"),
        ("John XXIII", 1, "the Twenty-third", "ðə ˌtwɛntiˈθɝd"),
        ("Louis XI", 1, "the Eleventh", "ði ɪˈlɛvənθ"),
    ])
    internal func `REQ-WF-9 D-511 after a name a numeral is its rank`(
        query: String, index: Int, text: String, sound: String
    ) throws {
        let rank = try #require(Self.rank(query, index))
        #expect(rank.isRank)
        #expect(rank.text == text)
        #expect(rank.sound == sound)
    }

    @Test(arguments: [
        ("phase ii", 1, "two", "ˈtu"), ("Mark II", 1, "two", "ˈtu"),
        ("type III diabetes", 1, "three", "ˈθɹi"), ("title IX", 1, "nine", "ˈnaɪn"),
        ("stage iv", 1, "four", "ˈfɔɹ"), ("chapter xi", 1, "eleven", "ɪˈlɛvən"),
        ("part xxiii", 1, "twenty-three", "ˌtwɛntiˈθɹi"),
    ])
    internal func `D-511 after another word a numeral is its number`(
        query: String, index: Int, text: String, sound: String
    ) throws {
        let number = try #require(Self.number(query, index))
        #expect(!number.isRank)
        #expect(number.text == text)
        #expect(number.sound == sound)
    }

    @Test
    internal func `D-511 a number has two letters at least and a rank has one`() {
        // Below the limit: a single letter is no number, whichever it is and however it is typed.
        for letter in ["i", "I", "v", "V", "x", "X"] {
            #expect(Self.number("gen \(letter)", 1) == nil, "\(letter)")
            #expect(Self.number("vitamin \(letter)", 1) == nil, "\(letter)")
        }
        // At the limit: two letters.
        #expect(Self.number("phase ii", 1)?.text == "two")
        #expect(Self.number("phase xx", 1)?.text == "twenty")
        // Above it: more letters.
        #expect(Self.number("phase xviii", 1)?.text == "eighteen")
        // A rank, at the end of a name, may be one letter.
        #expect(Self.rank("Osman I", 1)?.text == "the First")
    }

    @Test(
        arguments: [
            // A single letter is a rank at the end of a name, at a comma, and before "of", "the".
            ("Charles V", true), ("Charles V, King", true), ("Charles V of France", true),
            ("Charles V the Wise", true), ("Louis I of Hungary", true),
            ("Charles X of France", true),
            ("charles v", true), ("Charles V ", true), ("Charles V / Karl V", true),
            // Before another word it is a letter: *Henry V* is a play, *Charles V Spain* is not.
            ("Charles V Spain", false), ("Henry V Shakespeare", false), ("Louis I Hungary", false),
            ("Charles X France", false), ("Charles V of", true),
            // Two letters and more are a rank wherever they stand.
            ("Henry VIII Tudor", true), ("Louis II Bavaria", true), ("Charles XVI Gustaf", true),
        ] as [(String, Bool)])
    internal func `D-511 a single letter is a rank only where the name ends`(
        query: String, isRank: Bool
    ) {
        #expect((Self.rank(query, 1) != nil) == isRank)
    }

    @Test
    internal func `D-511 a number is not read for the first word`() {
        #expect(Self.number("ii phase", 0) == nil)
        #expect(Self.number("ii", 0) == nil)
        #expect(Self.rank("ii phase", 0) == nil)
    }

    @Test
    internal func `D-511 a number is never read after a little word of P-WF-4`() {
        // *IV* is the drip, *vi* the editor, after *an*, *the*, and the rest.
        for little in KitConstants.littleWords {
            #expect(Self.number("\(little) ii", 1) == nil, "\(little)")
            #expect(Self.number("\(little.uppercased()) iv", 1) == nil, "\(little)")
        }
        // Another word before it, even one that looks like a little one, is no little word.
        for other in ["this", "ale", "theo", "ofa", "andy", "phase"] {
            #expect(Self.number("\(other) ii", 1)?.text == "two", "\(other)")
        }
    }

    @Test
    internal func `P-WF-5 every numeral from one to twenty-three has its rank and its number`()
        throws
    {
        #expect(Self.numerals.count == KitConstants.ordinals.count)
        #expect(Self.numerals.count == KitConstants.cardinals.count)
        for (place, numeral) in Self.numerals.enumerated() {
            #expect(NameNumeral.isNumeral(numeral), "\(numeral)")
            let rank = try #require(Self.rank("Osman \(numeral)", 1), "\(numeral)")
            #expect(rank.text == "the " + Self.ordinals[place], "\(numeral)")
            #expect(KitConstants.ordinals[place].word == Self.ordinals[place], "\(numeral)")
            #expect(KitConstants.cardinals[place].word == Self.cardinals[place], "\(numeral)")
            // A single letter is a number nowhere: I, V, and X.
            let number = Self.number("phase \(numeral)", 1)
            #expect(number?.text == (numeral.count > 1 ? Self.cardinals[place] : nil), "\(numeral)")
        }
    }

    @Test
    internal func `P-WF-5 every number is valid American IPA after another word`() throws {
        // A number follows a word, as in "ˈfeɪz ˈtu", so a number of one syllable keeps its mark.
        for cardinal in KitConstants.cardinals {
            let said = "ˈfeɪz " + cardinal.sound
            #expect(try AmericanIPA(said).text == said, "\(cardinal.word)")
        }
    }

    @Test(arguments: [
        ("XXIV", false), ("xxiv", false), ("XL", false), ("IIII", false), ("VX", false),
        ("", false), ("mix", false), ("x1", false), ("II.", false), (" ii", false),
    ])
    internal func `P-WF-5 a word that is no numeral up to XXIII is none`(
        word: String, isNumeral: Bool
    ) {
        #expect(NameNumeral.isNumeral(word) == isNumeral)
    }

    @Test(arguments: ["XXIV", "xxiv", "XL", "IIII", "VX", "mix"])
    internal func `P-WF-5 a numeral after twenty-three is neither a rank nor a number`(
        word: String
    ) {
        #expect(Self.rank("Louis \(word)", 1) == nil)
        #expect(Self.number("phase \(word)", 1) == nil)
    }

    @Test(arguments: ["ii", "XXI", "x", "Xi", "vI", "xxiii", "I", "XVIII"])
    internal func `P-WF-5 a numeral is read in capitals or not`(word: String) {
        #expect(NameNumeral.isNumeral(word))
    }

    @Test(arguments: [
        ("Xi", true), ("Vi", true), ("Ii", true), ("Xii", true), ("Ix", true),
        ("XI", false), ("xi", false), ("xI", false), ("VI", false), ("vi", false),
        ("X", false), ("x", false), ("", false), ("Xi2", false), ("X-i", false),
    ])
    internal func `D-511 a numeral typed with one capital is written as a name is`(
        word: String, isWritten: Bool
    ) {
        #expect(NameNumeral.isWrittenAsName(word) == isWritten)
    }

    @Test(arguments: [
        "basil", "carol", "christian", "clement", "innocent", "paschal", "rama", "seti",
        "severus", "urban",
    ])
    internal func `P-WF-6 a name of popes and kings that is an everyday word has a rank after it`(
        name: String
    ) {
        #expect(NameNumeral.isRegnalName(name))
        #expect(NameNumeral.isRegnalName(name.capitalized))
        #expect(NameNumeral.isRegnalName(name.uppercased()))
    }

    @Test(arguments: [
        "henry", "john", "phase", "mark", "urbane", "urbans", "clemen", "carols", "basils",
        "grace", "",
    ])
    internal func `P-WF-6 another word is none of them`(word: String) {
        #expect(!NameNumeral.isRegnalName(word))
    }

    @Test(arguments: [
        ("Malcolm X", 1), ("malcolm x", 1), ("MALCOLM X", 1), ("Lil Nas X", 2),
        ("lil nas x", 2), ("Jamie xx", 1), ("jamie xx", 1), ("JAMIE XX", 1),
    ])
    internal func `P-WF-5 a name that keeps its letters has no rank and no number`(
        query: String, index: Int
    ) {
        #expect(Self.rank(query, index) == nil)
        #expect(Self.number(query, index) == nil)
    }

    @Test(arguments: [
        ("Jamie xxi", 1, "the Twenty-first"), ("James xx", 1, "the Twentieth"),
        ("Malcolm XI", 1, "the Eleventh"), ("Lil Nas XX", 2, "the Twentieth"),
    ])
    internal func `P-WF-5 another name with the same letters has its rank`(
        query: String, index: Int, text: String
    ) {
        #expect(Self.rank(query, index)?.text == text)
    }
}
