import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of which Wiktionary pronunciations become American ones (A-7, D-140).
internal struct WiktionarySelectionTests {
    /// Decodes an English entry with the given sounds, written as the extract writes them.
    ///
    /// - Parameters:
    ///   - sounds: The sounds' JSON.
    ///   - pos: The part of speech.
    /// - Returns: The entry.
    /// - Throws: `DecodingError` for JSON that does not decode.
    private static func entry(_ sounds: String, pos: String = "noun") throws -> WiktionaryEntry {
        let line = #"{"word": "test", "pos": "\#(pos)", "lang_code": "en", "sounds": [\#(sounds)]}"#
        return try JSONDecoder().decode(WiktionaryEntry.self, from: Data(line.utf8))
    }

    /// The transcriptions chosen from some sounds.
    ///
    /// - Parameters:
    ///   - sounds: The sounds' JSON.
    ///   - pos: The part of speech.
    /// - Returns: The chosen transcriptions and the reasons of the rows rejected.
    /// - Throws: `DecodingError` for JSON that does not decode.
    private static func chosen(_ sounds: String, pos: String = "noun") throws
        -> (ipa: [String], reasons: [String])
    {
        let result = WiktionarySelection.choose(try entry(sounds, pos: pos), location: "test")
        return (result.sounds.compactMap(\.ipa), result.rejects.map(\.reason.description))
    }

    @Test
    internal func `A-7 US-tagged pronunciations are taken over untagged ones`() throws {
        let result = try Self.chosen(
            #"{"ipa": "/kæt/", "tags": ["US"]}, {"ipa": "/kɑt/"}, {"ipa": "/kæt/", "tags": ["UK"]}"#
        )
        #expect(result.ipa == ["/kæt/"])
    }

    @Test
    internal func `A-7 General American counts as US`() throws {
        let result = try Self.chosen(
            #"{"ipa": "/kæt/", "tags": ["General-American", "Received-Pronunciation"]}"#)
        #expect(result.ipa == ["/kæt/"])
    }

    @Test
    internal func `A-7 untagged pronunciations are taken where none is tagged US`() throws {
        let result = try Self.chosen(
            #"{"ipa": "/dɪˈluː.luː/"}, {"ipa": "[x]"}, {"ipa": "/a/", "tags": ["UK"]}"#)
        #expect(result.ipa == ["/dɪˈluː.luː/"])
    }

    @Test
    internal func `A-7 an entry tagged only for another accent gives nothing and is logged`() throws
    {
        let result = try Self.chosen(#"{"ipa": "/kɑːt/", "tags": ["UK"]}"#)
        #expect(result.ipa.isEmpty)
        #expect(result.reasons == ["other accents only (A-7)"])
    }

    @Test
    internal func `D-140 a US region counts as another accent`() throws {
        let result = try Self.chosen(#"{"ipa": "/təˈmɑɹə/", "tags": ["New-York-City"]}"#)
        #expect(result.ipa.isEmpty)
    }

    @Test
    internal func `D-140 a qualified pronunciation is skipped and logged`() throws {
        let result = try Self.chosen(
            #"{"ipa": "/ˈhilɪkɑptɚ/", "tags": ["US", "dated"]}, "#
                + #"{"ipa": "/ˈhɛlɪkɑptɚ/", "tags": ["US"]}"#
        )
        #expect(result.ipa == ["/ˈhɛlɪkɑptɚ/"])
        #expect(result.reasons == ["skipped qualifier dated (D-140)"])
    }

    @Test
    internal func `D-140 an untagged pronunciation with a note is not untagged`() throws {
        let result = try Self.chosen(#"{"ipa": "/mʌnθ/"}, {"ipa": "/mʊnt/", "note": "Dublin"}"#)
        #expect(result.ipa == ["/mʌnθ/"])
        #expect(result.reasons == ["untagged with a note (D-140)"])
    }

    @Test
    internal func `D-140 a tag in no list rejects its pronunciation`() throws {
        let result = try Self.chosen(#"{"ipa": "/kæt/", "tags": ["Mars"]}"#)
        #expect(result.ipa.isEmpty)
        #expect(result.reasons == ["unknown tag Mars"])
    }

    @Test
    internal func `D-142 a sound for another part of speech is left to that entry`() throws {
        let sounds =
            #"{"ipa": "/ˈɹɛkɚd/", "tags": ["US", "noun"]}, "#
            + #"{"ipa": "/ɹɪˈkɔɹd/", "tags": ["US", "verb"]}"#
        #expect(try Self.chosen(sounds, pos: "verb").ipa == ["/ɹɪˈkɔɹd/"])
        #expect(try Self.chosen(sounds, pos: "noun").ipa == ["/ˈɹɛkɚd/"])
    }
}
