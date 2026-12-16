import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of REQ-IMP-4's changes in M11: the word count, the surname, and w (D-169, D-175, D-176).
internal struct PronouncedPartWordsTests {
    /// The part of one name for one pronunciation.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - ipa: The pronunciation.
    ///   - surname: The surname before the comma, if any.
    /// - Returns: The part, or nil.
    /// - Throws: `IPAError` for an invalid pronunciation.
    private static func part(_ name: String, _ ipa: String, surname: String? = nil) throws
        -> String?
    {
        PronouncedPart.part(
            of: name, surname: surname, readings: [try AmericanIPA(ipa)], kind: .person)
    }

    @Test
    internal func `D-169 a whole name never takes a pronunciation of fewer words`() throws {
        #expect(try Self.part("Laguna Hills", "ləˈɡunə") == "Laguna")
        #expect(try Self.part("Ayn Rand", "aɪn") == "Ayn")
        #expect(try Self.part("Sean Penn", "ʃɔn") == "Sean")
        // A hyphenated name still fits whole.
        #expect(try Self.part("Notre-Dame", "ˌnɑtɹə ˈdɑm") == "Notre-Dame")
    }

    @Test
    internal func `D-176 a surname of several words is one candidate`() throws {
        #expect(try Self.part("Robert De Niro", "dəˈnɪɹoʊ", surname: "De Niro") == "De Niro")
        // D-194: without the comma, the particle joins the word after it.
        #expect(try Self.part("Robert De Niro", "dəˈnɪɹoʊ") == "De Niro")
        #expect(
            try Self.part("Robert De Niro", "ˈɹɑbɚt dəˈnɪɹoʊ", surname: "De Niro")
                == "Robert De Niro")
        // A surname of one word adds nothing.
        #expect(try Self.part("Jodi Picoult", "piˈkoʊ", surname: "Picoult") == "Picoult")
    }

    @Test
    internal func `D-176 the joined surname is never chosen with one of its own words`() throws {
        #expect(
            try Self.part("Leslie Van Houten", "ˈvænhaʊtən ˈhaʊtən", surname: "Van Houten")
                == nil)
    }

    @Test
    internal func `D-175 w begins with j and hu as well`() throws {
        #expect(try Self.part("Juan Soto", "ˈwɑn ˈsoʊtoʊ") == "Juan Soto")
        #expect(try Self.part("John Huang", "wɑŋ") == "Huang")
    }
}
