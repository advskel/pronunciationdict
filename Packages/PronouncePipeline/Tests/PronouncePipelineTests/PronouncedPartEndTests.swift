import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of REQ-IMP-4's changes in R2: the end of a fit, the side a name is sought from,
/// particles, and hyphenated words (D-194, D-195, D-202).
internal struct PronouncedPartEndTests {
    /// The part of one name for one pronunciation.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - ipa: The pronunciation.
    ///   - kind: The entry's kind.
    ///   - surname: The surname before the comma, if any.
    /// - Returns: The part, or nil.
    /// - Throws: `IPAError` for an invalid pronunciation.
    private static func part(
        _ name: String, _ ipa: String, kind: EntryKind = .person, surname: String? = nil
    ) throws -> String? {
        PronouncedPart.part(
            of: name, surname: surname, readings: [try AmericanIPA(ipa)], kind: kind)
    }

    @Test
    internal func `D-202 a candidate must end as its last sound can`() throws {
        #expect(try Self.part("Kuwait City", "kʊˈweɪt", kind: .place) == "Kuwait")
        #expect(try Self.part("Cache County", "kæʃ", kind: .place) == "Cache")
        #expect(try Self.part("Shea Stadium", "ʃeɪ", kind: .place) == "Shea")
        #expect(try Self.part("Sun Tzu", "ˌsʊnˈsu") == nil)
        #expect(try Self.part("Southern Paiute people", "ˈpaɪjut", kind: .topic) == "Paiute")
        #expect(try Self.part("Saniyya Sidney", "səˈnaɪə") == "Saniyya")
        #expect(try Self.part("Edward Elgar", "ˈɛlɡɑɹ", kind: .topic) == "Elgar")
    }

    @Test
    internal func `D-202 table 3.3 skips a silent e and silent final letters`() {
        let examples: [(String, String)] = [
            ("gaulle", "l"), ("basque", "k"), ("charles", "l"), ("nantes", "t"),
            ("honneth", "t"), ("dumas", "ɑ"), ("bordeaux", "oʊ"), ("renault", "oʊ"),
            ("proulx", "u"), ("nineveh", "ə"), ("leigh", "i"), ("sioux", "u"), ("jose", "eɪ"),
            ("artois", "ɑ"), ("pittsburgh", "ɡ"), ("guinea", "i"), ("kiev", "f"),
            ("koch", "tʃ"), ("bach", "k"), ("peabody", "i"), ("worcester", "ɚ"),
            ("aegeae", "aɪ"), ("czudaj", "aɪ"), ("mohegan", "n"), ("strong", "ŋ"),
        ]
        for (letters, sound) in examples {
            #expect(PronouncedPart.canEnd(letters, lastSound: sound), "\(sound) \(letters)")
        }
        // A non-rhotic transcription ends in ə where the spelling has r.
        #expect(PronouncedPart.canEnd("worcester", lastSound: "ə"))
        #expect(PronouncedPart.canEnd("edinburgh", lastSound: "ə"))
        #expect(!PronouncedPart.canEnd("city", lastSound: "t"))
        #expect(!PronouncedPart.canEnd("county", lastSound: "ʃ"))
        #expect(!PronouncedPart.canEnd("stadium", lastSound: "eɪ"))
        #expect(!PronouncedPart.canEnd("equiano", lastSound: "ə"))
        #expect(!PronouncedPart.canEnd("scythians", lastSound: "ə"))
    }

    @Test
    internal func `D-202 a place, an organization, or a topic takes the first word that fits`()
        throws
    {
        #expect(try Self.part("Sioux City", "su", kind: .place) == "Sioux")
        #expect(try Self.part("Sioux Lee", "li", kind: .place) == "Lee")
        #expect(try Self.part("Lee Lee", "li", kind: .organization) == "Lee")
        #expect(try Self.part("Bean Bean", "bin", kind: .topic) == "Bean")
        // A person or a name takes the last.
        #expect(try Self.part("Paul Lee Tan", "li") == "Lee")
        #expect(try Self.part("Karl Marx Marx", "mɑɹks", kind: .name) == "Marx")
    }

    @Test
    internal func `D-194 a particle never stands alone and joins the word after it`() throws {
        #expect(try Self.part("Charles de Gaulle", "dəˈɡoʊl") == "de Gaulle")
        #expect(try Self.part("Charles de Gaulle", "ˈʃɑɹl də ˈɡoʊl") == "Charles de Gaulle")
        #expect(try Self.part("Le Jeune", "ləˈʒun") == "Le Jeune")
        #expect(try Self.part("Ursula K. Le Guin", "ləˈɡwɪn") == "Le Guin")
        #expect(try Self.part("Anna of Arendelle", "ˈɑnə") == "Anna")
        #expect(try Self.part("Johannes van der Waals", "ˈvæn dɚ ˈwɑlz") == "van der Waals")
        #expect(try Self.part("Don Van Vliet", "væn ˈvlit") == "Van Vliet")
        // A particle joined to its word must be pronounced too.
        #expect(try Self.part("Book of Omni", "ˈɑmnaɪ", kind: .topic) == "Omni")
        #expect(try Self.part("Isle of Wight", "waɪt", kind: .place) == "Wight")
        #expect(try Self.part("Principality of Achaea", "əˈkiə", kind: .place) == "Achaea")
        #expect(try Self.part("Des Moines River", "dəˈmɔɪn", kind: .place) == "Des Moines")
        // A particle is not a part by itself.
        #expect(try Self.part("Peter De Groot", "də") == nil)
    }

    @Test
    internal func `D-194 a surname of several words beats its own words`() throws {
        #expect(try Self.part("Peter De Vries", "dəˈvɹiz", surname: "De Vries") == "De Vries")
        #expect(try Self.part("Jere Van Dyk", "vænˈdaɪk", surname: "Van Dyk") == "Van Dyk")
        #expect(
            try Self.part("Gael Garcia Bernal", "ɡɑɹˈsiə bɚˈnɑl", surname: "Garcia Bernal")
                == "Garcia Bernal")
        #expect(
            try Self.part("Gael Garcia Bernal", "bɚˈnɑl", surname: "Garcia Bernal") == "Bernal")
    }

    @Test
    internal func `D-195 a hyphenated word is tried whole before its parts`() throws {
        #expect(try Self.part("Camille Saint-Saëns", "sænˈsɑns") == "Saint-Saëns")
        #expect(try Self.part("Henri de Saint-Simon", "sænsiˈmɔn") == "Saint-Simon")
        #expect(try Self.part("Tom Butler-Bowdon", "ˈboʊdən") == "Bowdon")
    }

    @Test
    internal func `D-195 parts of one word keep their hyphen and never join their word`() throws {
        #expect(
            try Self.part("Winnie Madikizela-Mandela", "ˌmɑdikiˈzɛlə mænˈdɛlə")
                == "Madikizela-Mandela")
        #expect(try Self.part("Kofi Owusu-Ansah", "oʊˈwusu ˈɑnsɑ") == "Owusu-Ansah")
    }

    @Test
    internal func `REQ-IMP-4 sentence punctuation is not part of a spelling`() throws {
        #expect(try Self.part("Xena, Saskatchewan", "ˈzinə", kind: .place) == "Xena")
        #expect(
            try Self.part("Online analytical processing (OLAP)", "ˈoʊlæp", kind: .topic)
                == "OLAP")
        #expect(try Self.part("Bernadette \"Bebe\" Neuwirth", "ˈbibi ˈnuwɝθ") == "Bebe Neuwirth")
        #expect(try Self.part("Lugosi,", "ləˈɡoʊsi") == "Lugosi")
    }
}
