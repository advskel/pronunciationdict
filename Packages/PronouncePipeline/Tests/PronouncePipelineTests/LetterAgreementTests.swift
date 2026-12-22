import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of which word of a name agrees with a pronunciation (`05` table 3.4, REQ-IMP-4, D-408).
internal struct LetterAgreementTests {
    /// How well a word agrees with a pronunciation.
    ///
    /// - Parameters:
    ///   - text: The word.
    ///   - ipa: The pronunciation, one word.
    /// - Returns: The share.
    /// - Throws: An error for a pronunciation that is not valid.
    private static func share(_ text: String, _ ipa: String) throws -> Double {
        LetterAgreement.share(
            of: text, with: try #require(try AmericanIPA(ipa).phonemesByWord.first))
    }

    @Test
    internal func `D-408 the share is of the consonants both have, in order`() throws {
        #expect(try Self.share("Ladoga", "ˈlædəɡə") == 1)
        #expect(try Self.share("Lake", "ˈlædəɡə") == 0.4)
        #expect(try Self.share("Io", "ˈaɪoʊ") == 1)
        #expect(try Self.share("Io", "bi") == 0)
        // ɝ and ɚ hold an r, and j is not counted.
        #expect(try Self.share("Burr", "bɝ") == 1)
        #expect(try Self.share("Cuba", "ˈkjubə") == 1)
    }

    @Test
    internal func `D-408 doubled letters, a silent h, and a late w do not count`() throws {
        #expect(try Self.share("Kuhl", "kul") == 1)
        #expect(try Self.share("Rhett", "ɹɛt") == 1)
        #expect(try Self.share("Shaw", "ʃɔ") == 1)
        #expect(try Self.share("Omaha", "ˈoʊməˌhɑ") == 1)
        #expect(try Self.share("Wye", "waɪ") == 1)
    }

    @Test
    internal func `D-408 the word that agrees clearly better is the one pronounced`() throws {
        for (name, ipa, kind, part) in [
            ("Lake Ladoga", "ˈlædəɡə", EntryKind.place, "Ladoga"),
            ("River Rea", "ɹeɪ", .place, "Rea"),
            ("Teyana Taylor", "tiˈɑnə", .person, "Teyana"),
            ("Chevy Chase", "ˈtʃɛvi", .person, "Chevy"),
            // D-202 still decides where nothing agrees clearly better.
            ("Cal Kuhl", "kul", .person, "Kuhl"), ("Lake Lago", "leɪk", .place, "Lake"),
        ] {
            #expect(
                PronouncedPart.part(
                    of: name, surname: nil, readings: [try AmericanIPA(ipa)], kind: kind) == part,
                "\(name)")
        }
    }
}
