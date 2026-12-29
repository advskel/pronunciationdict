import Testing

@testable import PronounceKit

/// Tests of telling which Japanese sound is a name's (`05` §3, R8-28), on Wiktionary's own lines.
internal struct JapaneseReadingTests {
    @Test(arguments: [
        ("Fujimoto", "藤本", ["[to̞ːhõ̞ɴ]", "[ɸɯ̟ʑimo̞to̞]"], "[ɸɯ̟ʑimo̞to̞]"),
        ("daikon", "大根", ["[o̞ːne̞]", "[da̠ikõ̞ɴ]"], "[da̠ikõ̞ɴ]"),
        ("koku", "石", ["[iɕi]", "[ko̞kɯ̟]"], "[ko̞kɯ̟]"),
        ("mikan", "蜜柑", ["[mʲik̚kã̠ɴ]", "[mʲikã̠ɴ]"], "[mʲikã̠ɴ]"),
        ("Kisshōten", "吉祥天", ["[kʲit͡ɕiʑo̞ːtẽ̞ɴ]", "[kʲiɕːo̞ːtẽ̞ɴ]"], "[kʲiɕːo̞ːtẽ̞ɴ]"),
        ("Mikazu", "三一", ["[sã̠ɰ̃it͡ɕi]", "[mʲiːt͡ɕi]", "[mʲika̠zɨ]"], "[mʲika̠zɨ]"),
        ("Asahi", "朝日", ["[a̠sa̠çi]"], "[a̠sa̠çi]"),
        ("Kenjirō", "謙治郎", ["[kẽ̞ɲ̟d͡ʑiɾo̞ː]"], "[kẽ̞ɲ̟d͡ʑiɾo̞ː]"),
        ("hakkin", "白金", ["[ha̠k̚ʲkʲĩɴ]"], "[ha̠k̚ʲkʲĩɴ]"),
        ("Kanmuri", "冠", ["[kã̠mːɯ̟ɾʲi]"], "[kã̠mːɯ̟ɾʲi]"),
        ("Kwannon", "観音", ["[kã̠nːõ̞ɴ]"], "[kã̠nːõ̞ɴ]"),
    ])
    internal func `REQ-ENT-10 a Japanese name has the sound that says it`(
        _ name: String, _ written: String, _ sounds: [String], _ expected: String
    ) {
        #expect(JapaneseReading.choose(from: sounds, saying: name, written: written) == expected)
    }

    @Test(arguments: [
        ("Hirano", "平野", "[he̞ːja̠]"), ("Taira", "平", "[çiɾa̠]"), ("Kan", "菅", "[sɨɡe̞]"),
        ("Yamakuchi", "山口", "[ja̠ma̠ɡɯ̟t͡ɕi]"), ("Kohara", "古原", "[ko̞ɡa̠ɾa̠]"),
    ])
    internal func `REQ-ENT-10 a sound of another reading is not the name's`(
        _ name: String, _ written: String, _ sound: String
    ) {
        #expect(JapaneseReading.choose(from: [sound], saying: name, written: written) == nil)
    }

    @Test
    internal func `REQ-ENT-10 the length of a vowel decides only between two sounds`() {
        let sounds = ["[sɨdo̞ː]", "[sɨːdo̞ː]"]
        let choose = { (name: String, sounds: [String]) in
            JapaneseReading.choose(from: sounds, saying: name, written: "数藤")
        }
        #expect(choose("Sūdō", sounds) == "[sɨːdo̞ː]")
        #expect(choose("Sudō", sounds) == "[sɨdo̞ː]")
        #expect(choose("Sudo", sounds) == "[sɨdo̞ː]")
        // *Oki* and *Ōki*, ouji and ōji.
        #expect(choose("Oki", ["[o̞ːkʲi]"]) == "[o̞ːkʲi]")
        #expect(choose("ouji", ["[o̞ːʑi]"]) == "[o̞ːʑi]")
    }

    @Test
    internal func `REQ-ENT-10 a sound without a way to tell stays`() {
        // Written with Latin letters, the word is no romanized name.
        #expect(
            JapaneseReading.choose(from: ["[ɕiːe̞mɯ̟]"], saying: "CM", written: "CM")
                == "[ɕiːe̞mɯ̟]")
        // No Japanese sound is written with this letter.
        #expect(
            JapaneseReading.choose(from: ["[θa]"], saying: "Taira", written: "平") == "[θa]")
        #expect(JapaneseReading.choose(from: [], saying: "Taira", written: "平") == nil)
    }
}
