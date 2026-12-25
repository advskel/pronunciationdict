import Testing

@testable import PronounceKit

/// Tests how a name in pinyin is read and said (REQ-CONV-7, D-485 to D-488).
@Suite
internal struct PinyinReadingTests {
    /// The respelling of a name in pinyin.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - characters: How many characters write it, if known.
    ///   - known: A sound given by someone who knew them, if any.
    /// - Returns: The respelling, or nil when the name is not pinyin.
    private func respelled(_ spelling: String, characters: Int? = nil, near known: String? = nil)
        -> String?
    {
        PinyinReading(
            spelling, characters: characters, near: known.flatMap { try? AmericanIPA($0) })?
            .sound.map { RespellingConverter.respell($0).text }
    }

    @Test(arguments: [
        ("Ci", "TSUH"), ("Zi", "DZUH"), ("Si", "SUH"), ("Zhi", "JUR"), ("Chi", "CHUR"),
        ("Shi", "SHUR"), ("Ri", "RUR"), ("Chen", "CHUN"), ("Guo", "GWOH"), ("Yi", "YEE"),
        ("Huang", "HWAHNG"), ("Hui", "HWAY"), ("Wang", "WAHNG"), ("Xiao", "SHYOW"),
        ("Shao", "SHOW"), ("Qiu", "CHYOH"), ("Jiu", "JYOH"), ("Cao", "TSOW"), ("Liu", "LYOH"),
        ("Bang", "BAHNG"), ("Yuan", "yoo-EN"), ("Yue", "yoo-EH"), ("Lü", "LOO"), ("Lv", "LOO"),
        ("Zhuge", "joo-GUH"), ("Xuanzang", "shwen-DZAHNG"), ("Zhenyi", "jun-YEE"),
        ("Cixi", "tsuh-SHEE"), ("Yuanyuan", "yoo-en-yoo-EN"), ("Zemin", "dzuh-MIN"),
        ("Xi'an", "shee-AHN"), ("Xi’an", "shee-AHN"), ("Xian", "SHYEN"),
        ("Chuan-yi", "chwahn-YEE"), ("Dezhao", "duh-JOW"),
    ])
    internal func `REQ-CONV-7 a name is said by the table`(name: String, respelling: String) {
        #expect(respelled(name) == respelling)
    }

    @Test
    internal func `REQ-CONV-7 the table has every syllable and each is valid`() throws {
        #expect(PinyinTable.sounds.count == 410)
        for (syllable, said) in PinyinTable.sounds {
            let sound = try #require(PinyinReading(syllable)?.sound, "\(syllable)")
            #expect(sound.syllableCounts == [said.count], "\(syllable)")
        }
    }

    @Test
    internal func `REQ-CONV-7 a spelling is cut as its characters and its known sound say`() {
        // With one character it is a syllable; with two it cannot be.
        #expect(respelled("Xian", characters: 1) == "SHYEN")
        #expect(respelled("Xian", characters: 2) == "shee-AHN")
        #expect(respelled("Xiao", characters: 4) == nil)
        // An apostrophe would stand in Chang'en, so it is Chan-gen, unless its sound is known.
        #expect(respelled("Changen") == "chahn-GUN")
        #expect(respelled("Changen", near: "ˌtʃɑŋˈʌn") == "chahng-UN")
        // A known sound never cuts a syllable that is one.
        #expect(respelled("Guyuan", near: "ˌɡujˈwɑn") == "goo-yoo-EN")
    }

    @Test(arguments: ["Hsien", "Tsai", "Kerry", "Leung", "", "'", "Ci4", "Щи"])
    internal func `REQ-CONV-7 another spelling is not read`(name: String) {
        #expect(PinyinReading(name) == nil)
    }

    @Test
    internal func `REQ-CONV-7 each word of a name has its own stress`() {
        #expect(PinyinReading("Li Na")?.sound?.text == "ˈli ˈnɑ")
        #expect(PinyinReading("Aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") == nil)
    }

    @Test
    internal func `D-488 an unknown word is pinyin only when it is clearly so`() {
        for word in ["Zhenyi", "Zhuge", "Huaxi", "nixin", "Qianlong", "Xuanzang"] {
            #expect(PinyinReading(clearly: word) != nil, "\(word)")
        }
        // Shaquan and Balin have none of zh, xi, xu, and qi; Maxima begins no syllable with one
        // that is whole; Xiaoxiaoxiaoxiao is longer than P-PIN-1.
        for word in ["Shaquan", "Balin", "Maximus", "Xiaoxiaoxiaoxiao", "Peabody"] {
            #expect(PinyinReading(clearly: word) == nil, "\(word)")
        }
    }
}
