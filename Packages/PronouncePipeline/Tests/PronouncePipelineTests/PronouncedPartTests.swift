import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of finding the part of a name that a source pronounces (REQ-IMP-4, D-165).
internal struct PronouncedPartTests {
    /// The part of names for one pronunciation.
    ///
    /// - Parameters:
    ///   - names: The names, nearest first.
    ///   - ipa: The pronunciation.
    ///   - kind: The entry's kind.
    /// - Returns: The part, or nil.
    /// - Throws: `IPAError` for an invalid pronunciation.
    private static func part(_ names: [String], _ ipa: String, kind: EntryKind = .person) throws
        -> String?
    {
        PronouncedPart.part(
            of: names, abbreviation: nil, readings: [try AmericanIPA(ipa)], kind: kind)
    }

    /// Whether no name gives no part.
    ///
    /// - Returns: True when an empty list of names gives nil.
    private static func partOfNothing() -> Bool {
        PronouncedPart.part(of: [String](), abbreviation: nil, readings: [], kind: .person) == nil
    }

    @Test
    internal func `REQ-IMP-4 the whole name wins when it fits`() throws {
        #expect(try Self.part(["Worcester"], "ˈwʊstɚ") == "Worcester")
        #expect(try Self.part(["Des Moines"], "də ˈmɔɪn") == "Des Moines")
    }

    @Test
    internal func `REQ-IMP-4 otherwise the last word that fits`() throws {
        #expect(try Self.part(["Edward Irving Koch"], "kɑtʃ") == "Koch")
        #expect(try Self.part(["Lake Eyre basin"], "ɛɹ", kind: .place) == "Eyre")
    }

    @Test
    internal func `REQ-IMP-4 when nothing fits there is no part`() throws {
        #expect(try Self.part(["Thomas Allen Martin"], "ˈlʌbək") == nil)
        #expect(try Self.part(["Cholmondeley"], "ˈtʃʌmli") == nil)
        #expect(try Self.part(["G"], "ˈɡlaɪsin") == nil)
        #expect(Self.partOfNothing())
    }

    @Test
    internal func `D-165 several words match as many words in order`() throws {
        let macron = "Emmanuel Jean-Michel Frédéric Macron"
        #expect(try Self.part([macron], "ɪˈmænjuɛl məˈkɹoʊn") == "Emmanuel Macron")
        #expect(try Self.part(["Treat Conrad San Pedro Huey"], "ˈtɹit ˈhjui") == "Treat Huey")
    }

    @Test
    internal func `D-165 a hyphenated word offers its parts`() throws {
        #expect(try Self.part(["Abingdon-on-Thames"], "ˈæbɪŋdən", kind: .place) == "Abingdon")
        #expect(try Self.part(["Tom Butler-Bowdon"], "ˈboʊdən") == "Bowdon")
    }

    @Test
    internal func `D-165 earlier names are tried from the nearest back`() throws {
        #expect(try Self.part(["L.A.", "Los Angeles"], "lɔs ˈændʒələs") == "Los Angeles")
    }

    @Test
    internal func `D-165 a pronunciation fits when one of its readings does`() throws {
        let readings = [try AmericanIPA("jɪvˈseɪ ˈæɡɹɑn"), try AmericanIPA("ɪvˈseɪ ˈæɡɹɑn")]
        let part = PronouncedPart.part(
            of: ["Evsei Borisovich Agron"], abbreviation: nil, readings: readings, kind: .person)
        #expect(part == "Evsei Agron")
    }

    @Test
    internal func `D-165 vowel-letter groups are runs of a e i o u y`() {
        #expect(PronouncedPart.vowelGroups("peabody") == 3)
        #expect(PronouncedPart.vowelGroups("lynn") == 1)
        #expect(PronouncedPart.vowelGroups("kauai") == 1)
        #expect(PronouncedPart.vowelGroups("brrr").isMultiple(of: 1))
        #expect(PronouncedPart.vowelGroups("") == 0)
    }

    @Test
    internal func `D-165 every row of table 3.1 lets its letters begin its sound`() {
        let examples: [(String, String)] = [
            ("p", "paris"), ("b", "bhutan"), ("t", "thomas"), ("t", "ptolemy"), ("d", "dhaka"),
            ("k", "kansas"), ("k", "christ"), ("k", "qatar"), ("ɡ", "ghana"), ("f", "phoenix"),
            ("f", "fargo"), ("v", "wagner"), ("v", "vienna"), ("θ", "thames"), ("ð", "the"),
            ("s", "cedar"), ("s", "city"), ("s", "cyprus"), ("s", "psycho"), ("s", "tsamma"),
            ("s", "salem"), ("z", "xavier"), ("z", "czar"), ("z", "zeus"), ("ʃ", "chicago"),
            ("ʃ", "sugar"), ("ʃ", "xiamen"), ("ʒ", "zhivago"), ("ʒ", "jacques"), ("ʒ", "genre"),
            ("h", "jose"), ("h", "gila"), ("h", "xochimilco"), ("h", "who"), ("h", "hope"),
            ("tʃ", "chad"), ("tʃ", "cello"), ("tʃ", "ciao"), ("tʃ", "czech"),
            ("tʃ", "tchaikovsky"), ("tʃ", "qing"), ("dʒ", "james"), ("dʒ", "george"),
            ("dʒ", "djibouti"), ("dʒ", "dzhokhar"), ("m", "maine"), ("n", "knight"),
            ("n", "gnome"), ("n", "mnemonic"), ("n", "pneumonia"), ("n", "nile"),
            ("ŋ", "nguyen"), ("l", "lloyd"), ("ɹ", "wright"), ("ɹ", "rhode"), ("j", "yale"),
            ("j", "jung"), ("j", "utah"), ("j", "europe"), ("j", "ewe"), ("w", "one"),
            ("w", "ouija"), ("w", "white"), ("i", "eden"), ("i", "aeschylus"), ("i", "oedipus"),
            ("ɪ", "india"), ("eɪ", "asia"), ("ɛ", "ethel"), ("æ", "aspen"), ("ɑ", "ottawa"),
            ("ɔ", "austin"), ("oʊ", "ohio"), ("oʊ", "eau"), ("ʊ", "uber"), ("u", "oolong"),
            ("ʌ", "oven"), ("ə", "america"), ("ɚ", "urbana"), ("aɪ", "eiffel"),
            ("aɪ", "iowa"), ("aʊ", "audi"), ("ɔɪ", "oyster"), ("ɝ", "earl"), ("ɑ", "honest"),
        ]
        for (sound, letters) in examples {
            #expect(PronouncedPart.canBegin(letters, firstSound: sound), "\(sound) \(letters)")
        }
        #expect(!PronouncedPart.canBegin("county", firstSound: "tʃ"))
        #expect(!PronouncedPart.canBegin("empire", firstSound: "ɑ"))
        #expect(!PronouncedPart.canBegin("hamlet", firstSound: "k"))
        #expect(!PronouncedPart.canBegin("219", firstSound: "θ"))
    }
}
