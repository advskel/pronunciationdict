import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of what the English Wiktionary says of a name's origin (REQ-MRG-13, D-475, D-516).
internal struct NameOriginsTests {
    /// Whether a text about a name lets it have a form of a language.
    ///
    /// - Parameters:
    ///   - code: The language.
    ///   - text: The text.
    /// - Returns: True when the text names the language.
    /// - Throws: An error when the code is none.
    private static func allows(_ code: String, _ text: String) throws -> Bool {
        let language = try #require(LanguageTag(code))
        var origins = NameOrigins.unknown
        origins.add(text, of: "Name")
        #expect(origins.name(language, forKey: "name") == origins.allow(language, forKey: "name"))
        return origins.allow(language, forKey: "name")
    }

    @Test(arguments: [
        ("el", "From Late Latin Christophorus, from Koine Greek Χρῑστόφορος"),
        ("el", "From Byzantine Greek"), ("el", "From Medieval Greek"),
        ("el", "From Hellenistic Greek"), ("el", "from Mycenaean Greek"),
        ("de", "from the Old Frankish cognate of Old High German Hrodperht"),
        ("de", "from Middle High German Karl"), ("de", "From Early New High German"),
        ("de", "From Middle Low German"), ("fr", "in medieval French romance"),
        ("fr", "From Old Northern French"), ("fr", "From Old French"),
    ])
    internal func `D-516 an earlier stage of a language is not that language`(
        _ code: String, _ text: String
    ) throws {
        #expect(try !Self.allows(code, text))
    }

    @Test(arguments: [
        ("he", "From Biblical Hebrew מִיכָאֵל"), ("de", "A surname from Swiss German."),
        ("es", "A surname from Mexican Spanish."), ("de", "From High German"),
        ("de", "a North German surname"), ("el", "From Modern Greek"),
        ("fr", "From Old French Robert and French Robert"),
        ("de", "From Middle English, from German"),
    ])
    internal func `D-516 a living variety and Biblical Hebrew are the language`(
        _ code: String, _ text: String
    ) throws {
        #expect(try Self.allows(code, text))
    }

    @Test
    internal func `REQ-MRG-13 a language that an entry speaks of in passing is no origin (D-516)`()
        throws
    {
        var origins = NameOrigins.unknown
        origins.add(
            "The Jason of the New Testament is probably a Greek rendering of Joshua", of: "Jason")
        origins.add("A male given name from Greek", of: "Yannis")
        let greek = try #require(LanguageTag("el"))
        #expect(!origins.allow(greek, forKey: "jason"))
        #expect(origins.allow(greek, forKey: "yannis"))
        // The other languages of such a name are as its entry says.
        #expect(try !origins.allow(#require(LanguageTag("he")), forKey: "jason"))
        #expect(NameOrigins.unknown.allow(greek, forKey: "yannis"))
        #expect(!NameOrigins.unknown.allow(greek, forKey: "jason"))
    }
}
