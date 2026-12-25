import Testing

@testable import PronounceKit

/// Tests the names built from their words (REQ-WF-5 to REQ-WF-9, D-488, D-491).
@Suite
internal struct NamePartTests {
    /// An entry with one American pronunciation for each source.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - sounds: Each pronunciation's IPA with its source.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it is not valid.
    private func entry(_ spelling: String, _ kind: EntryKind, _ sounds: [(String, SourceCode)])
        throws -> Entry
    {
        try Entry(
            spelling: spelling,
            kind: kind,
            pronunciations: try sounds.map { ipa, source in
                try Pronunciation(
                    ipa: ipa,
                    language: .americanEnglish,
                    label: .common,
                    sources: [source],
                    confidence: 0.9)
            })
    }

    @Test
    internal func `REQ-WF-8 a little word and a numeral take their own sounds`() throws {
        let words = NameWord.words(of: "Ludwig II of Bavaria")
        #expect(words.map(\.text) == ["Ludwig", "II", "of", "Bavaria"])
        let numeral = try #require(NameNumeral(at: 1, of: words))
        #expect(NameWord.isLittle(at: 2, of: words))
        let built = try #require(
            WordForms.name(
                spelling: "Ludwig II of Bavaria",
                parts: [
                    .word(try entry("Ludwig", .name, [("ˈlʊdwɪɡ", .wikipedia)])),
                    .numeral(numeral),
                    .little(try entry("of", .word, [("ʌv", .wikipedia)])),
                    .word(try entry("Bavaria", .place, [("bəˈvɛɹiə", .generated)])),
                ]))
        let sound = try #require(built.pronunciations.first)
        #expect(sound.ipa == "ˈlʊdwɪɡ ðə ˈsɛkənd ʌv bəˈvɛɹiə")
        #expect(
            sound.americanIPA.map { RespellingConverter.respell($0).text }
                == "LUUD-wig thuh SEK-uhnd uv buh-VAIR-ee-uh")
        #expect(sound.sources == [.wikipedia, .generated])
        #expect(built.kind == .name)
        #expect(WordForms.builtFrom(built) == ["Ludwig", "the Second", "of", "Bavaria"])
    }

    @Test
    internal func `REQ-WF-8 a little word of two syllables loses its mark`() throws {
        let built = WordForms.name(
            spelling: "Ali ibn Zayd",
            parts: [
                .word(try entry("Ali", .name, [("ɑˈli", .wikipedia)])),
                .little(try entry("ibn", .word, [("ˈɪbən", .wikipedia)])),
                .word(try entry("Zayd", .name, [("zaɪd", .wikipedia)])),
            ])
        #expect(built?.pronunciations.first?.ipa == "ɑˈli ɪbən ˈzaɪd")
    }

    @Test
    internal func `REQ-WF-7 a Chinese name takes the table's sound`() throws {
        let liu = try entry("Liu", .name, [("ljoʊ", .pinyin), ("lu", .wikipedia)])
        let bang = try entry("Bang", .name, [("bæŋ", .wikipedia), ("bɑŋ", .pinyin)])
        let built = WordForms.name(spelling: "liu bang", parts: [.chinese(liu), .chinese(bang)])
        #expect(built?.pronunciations.first?.ipa == "ˈljoʊ ˈbɑŋ")
        #expect(built?.pronunciations.first?.sources == [.pinyin])
        #expect(built?.kind == .name)
        #expect(try entry("bang", .word, [("bæŋ", .pinyin)]).pinyinPronunciation == nil)
        #expect(!(liu.isGeneratedOnly))
        #expect(try entry("Ci", .name, [("tsʌ", .pinyin)]).isGeneratedOnly)
    }

    @Test(arguments: [
        ("Osman I", 1, "the First"), ("John III Sobieski", 1, "the Third"),
        ("Charles V, Holy Roman Emperor", 1, "the Fifth"), ("Henry V of France", 1, "the Fifth"),
        ("John Paul II", 2, "the Second"), ("louis xiv", 1, "the Fourteenth"),
        ("John XXIII", 1, "the Twenty-third"),
    ])
    internal func `REQ-WF-9 a numeral is a rank`(name: String, index: Int, rank: String) {
        #expect(NameNumeral(at: index, of: NameWord.words(of: name))?.text == rank)
    }

    @Test(arguments: [
        ("Malcolm X", 1), ("Lil Nas X", 2), ("James V Smith", 1), ("II Ludwig", 0),
        ("Louis XXIV", 1), ("Louis IIII", 1),
    ])
    internal func `REQ-WF-9 another letter is none`(name: String, index: Int) {
        #expect(NameNumeral(at: index, of: NameWord.words(of: name)) == nil)
    }

    @Test
    internal func `REQ-WF-9 every rank is valid American IPA`() throws {
        #expect(KitConstants.ordinals.count == 23)
        for ordinal in KitConstants.ordinals {
            #expect(try AmericanIPA(ordinal.sound).text == ordinal.sound, "\(ordinal.word)")
        }
    }

    @Test(arguments: [
        ("Al Gore", 0, false), ("Van Morrison", 0, false), ("Ali al-Rida", 1, true),
        ("Al-Kamil", 0, true), ("Kim Le", 1, false), ("The Hague", 0, true),
        ("Vincent van Gogh", 1, true), ("Park Chan-wook", 1, false),
    ])
    internal func `REQ-WF-8 a little word neither ends a name nor is a name of its own`(
        name: String, index: Int, isLittle: Bool
    ) {
        let words = NameWord.words(of: name).flatMap(\.pieces)
        #expect(NameWord.isLittle(at: index, of: words) == isLittle)
    }

    @Test
    internal func `REQ-KEY-5 a word knows the comma and the hyphen after it`() {
        #expect(
            NameWord.words(of: "Omar al-Bashir, Khartoum ")
                == [
                    NameWord(text: "Omar"), NameWord(text: "al-Bashir", isBeforeBreak: true),
                    NameWord(text: "Khartoum"),
                ])
        #expect(
            NameWord(text: "al-Bashir", isBeforeBreak: true).pieces
                == [
                    NameWord(text: "al", isBeforeHyphen: true),
                    NameWord(text: "Bashir", isBeforeBreak: true),
                ])
    }

    @Test
    internal func `REQ-WF-7 a word that is clearly pinyin is a guess by the table`() throws {
        let guess = try #require(PinyinReading.guess(of: "Zhenyi"))
        #expect(guess.pronunciations.map(\.ipa) == ["ˌdʒʌnˈji"])
        #expect(guess.pronunciations.map(\.label) == [.guess])
        #expect(guess.pronunciations.map(\.sources) == [[.pinyin]])
        #expect(guess.pinyinPronunciation != nil)
        #expect(PinyinReading.guess(of: "Shaquan") == nil)
    }
}
