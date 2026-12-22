import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of which word an article pronounces and what it is named for (REQ-IMP-4, D-411, D-416,
/// D-417, D-420, D-423).
internal struct WikipediaNamesTests {
    /// Imports one page made in the test.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - lead: The lead's wikitext.
    ///   - shortDescription: The short description, if any.
    /// - Returns: The import's result.
    /// - Throws: An error when the page cannot be made.
    private static func imported(
        _ title: String, _ lead: String, shortDescription: String? = nil
    ) throws -> ImportResult {
        var page: [String: Any] = [
            "title": title, "revisions": [["slots": ["main": ["content": lead]]]],
        ]
        if let shortDescription {
            page["pageprops"] = ["wikibase-shortdesc": shortDescription]
        }
        let data = try JSONSerialization.data(withJSONObject: page)
        let decoded = try JSONDecoder().decode(WikipediaPage.self, from: data)
        return WikipediaImporter().importPages([decoded])
    }

    /// The spellings a page gives, each with its IPA.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - lead: The lead's wikitext.
    /// - Returns: The spellings and the pronunciations.
    /// - Throws: An error when the page cannot be made.
    private static func words(_ title: String, _ lead: String) throws -> [String] {
        try imported(title, lead).records.map { record in
            "\(record.spelling): \(record.pronunciations.map(\.ipa).joined(separator: ", "))"
        }
    }

    @Test
    internal func `D-416 an abbreviation right before its pronunciation is what is said`() throws {
        // *States* fits the sounds by its first and last letters, and agrees with them less.
        #expect(
            try Self.words(
                "Committee on Foreign Investment in the United States",
                "The '''Committee on Foreign Investment in the United States''' ('''CFIUS''', "
                    + "{{IPAc-en|ˈ|s|ɪ|f|i|ə|s}}) reviews investments.")
                == ["CFIUS: ˈsɪfiəs"])
        // Nothing fits, since the first letter is said as its name.
        #expect(
            try Self.words(
                "Bring your own device",
                "'''Bring your own device''' ('''BYOD''' {{IPAc-en|ˌ|b|iː|_|w|aɪ|_|oʊ|_|ˈ|d|iː}})")
                == ["BYOD: ˌbi waɪ oʊ ˈdi"])
        // The long name is what is said, so the abbreviation stays out of it.
        #expect(
            try Self.words(
                "Dewey Decimal Classification",
                "'''Dewey Decimal Classification''' ('''DDC''') ({{IPAc-en|ˈ|d|uː|.|iː}})")
                == ["Dewey: ˈdui"])
        // Words stand between.
        #expect(
            try Self.words(
                "HMH", "'''Houghton''' ('''HMH''' by its stock symbol) {{IPAc-en|ˈ|h|oʊ|t|ən}}")
                == ["Houghton: ˈhoʊtən"])
    }

    @Test
    internal func `D-416 a plural under a singular title takes the title`() throws {
        let squirrel = "'''Squirrels''' ({{IPAc-en|ˈ|s|k|w|ɜːr|əl}}) are rodents."
        #expect(try Self.words("Squirrel", squirrel) == ["Squirrel: ˈskwɝəl"])
        let nuthatch = "The '''nuthatches''' ({{IPAc-en|ˈ|n|ʌ|t|h|æ|tʃ}}) are birds."
        #expect(try Self.words("Nuthatch", nuthatch) == ["nuthatch: ˈnʌthætʃ"])
        // Said with its s, it is the plural.
        let cichlids = "'''Cichlids''' ({{IPAc-en|ˈ|s|ɪ|k|l|ɪ|d|z}}) are fish."
        #expect(try Self.words("Cichlid", cichlids) == ["Cichlids: ˈsɪklɪdz"])
        let hughes = "'''James''' ({{IPAc-en|dʒ|eɪ|m}}) is a name."
        #expect(try Self.words("Jim", hughes) == ["James: dʒeɪm"])
    }

    @Test
    internal func `D-417 a transcription without the r at the word's end is refused`() throws {
        let walter = try Self.imported("Walter (name)", "'''Walter''' ({{IPAc-en|ˈ|w|ɒ|l|t|ə}})")
        #expect(walter.records.isEmpty)
        #expect(walter.rejects.map(\.reason) == [.britishTranscription(.missingR("Walter"))])
        // A local pronunciation stays, and so does an r said before the last vowel.
        #expect(
            try Self.words(
                "Worcester, Massachusetts",
                "'''Worcester''' ({{IPAc-en|local|ˈ|w|ʊ|s|t|ə}}) is a city.") == [
                    "Worcester: ˈwʊstə"
                ])
        #expect(
            try Self.words("Tampere", "'''Tampere''' ({{IPAc-en|ˈ|t|æ|m|p|ə|r|ə}}) is a city.")
                == ["Tampere: ˈtæmpəɹə"])
        // Of a template's two readings, the one with the r is kept.
        #expect(
            try Self.words("Glacier", "'''glacier''' ({{IPAc-en|ˈ|ɡ|l|eɪ|ʃ|ə|(|r|)}})")
                == ["glacier: ˈɡleɪʃɚ"])
    }

    @Test
    internal func `D-420 a page about someone's fate or something's past is named for them`()
        throws
    {
        let castile = "'''Philando Castile''' ({{IPAc-en|f|ᵻ|ˈ|l|æ|n|d|oʊ|_|k|æ|ˈ|s|t|iː|l}})"
        let slough = "'''Slough''' ({{IPAc-en|ˈ|s|l|aʊ}}) grew."
        for (title, lead, context) in [
            ("Killing of Philando Castile", castile, "Philando Castile"),
            ("History of Slough", slough, "Slough"),
            // Nobody of that name is in the title, which then says what the page is.
            ("Murder of Lesley Molseed", slough, "Murder of Lesley Molseed"),
        ] {
            let record = try #require(
                try Self.imported(title, lead, shortDescription: "2016 event").records.first)
            #expect(record.context == context)
            #expect(record.detail == (context == title ? "2016 event" : nil))
            #expect(record.reference == title)
        }
    }

    @Test
    internal func `D-423 a description loses the marks of italics`() throws {
        let hogwarts = try Self.imported(
            "Hogwarts",
            "'''Hogwarts''' ({{IPAc-en|ˈ|h|ɒ|ɡ|w|ɔːr|t|s}}) is a school.",
            shortDescription: "Fictional school in ''Harry Potter''")
        #expect(hogwarts.records.map(\.detail) == ["Fictional school in Harry Potter"])
    }

    @Test
    internal func `D-423 a figure of scripture or myth is no person`() throws {
        for (description, kind) in [
            ("Biblical prophet known for building an ark", EntryKind.myth),
            ("Legendary Greek king of Ithaca", .myth), ("Book of Mormon prophet", .myth),
            ("British biblical scholar (born 1975)", .person), ("Christian saint", .person),
        ] {
            let imported = try Self.imported(
                "Noah",
                "{{Infobox person}}\n'''Noah''' ({{IPAc-en|ˈ|n|oʊ|.|ə}}) built it.",
                shortDescription: description)
            #expect(imported.records.map(\.kind) == [kind], "\(description)")
        }
    }
}
