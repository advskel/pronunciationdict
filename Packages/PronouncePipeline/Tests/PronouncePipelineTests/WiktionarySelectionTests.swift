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
    internal func `D-140 a US region counts as another accent, beside US too`() throws {
        #expect(try Self.chosen(#"{"ipa": "/təˈmɑɹə/", "tags": ["New-York-City"]}"#).ipa.isEmpty)
        // The extract writes the region beside US (R2-27): *always*, *cold*.
        let always = try Self.chosen(
            #"{"ipa": "/ˈɔlwez/", "tags": ["US"]}, "#
                + #"{"ipa": "/ˈɔləs/", "tags": ["Southern-US", "US"]}, "#
                + #"{"ipa": "/kɔld/", "tags": ["Canada", "Northwestern", "US"]}"#
        )
        #expect(always.ipa == ["/ˈɔlwez/"])
    }

    @Test
    internal func `D-140 a direction beside US is a US region unless another country is named`()
        throws
    {
        let result = try Self.chosen(
            #"{"ipa": "/fɹi/", "tags": ["British", "General-American", "Southern", "Standard"]}, "#
                + #"{"ipa": "/fɹɪj/", "tags": ["Southern", "US"]}"#
        )
        #expect(result.ipa == ["/fɹi/"])
    }

    @Test
    internal func `D-218 a merger tag counts as another accent`() throws {
        let defend = try Self.chosen(
            #"{"ipa": "/dɪˈfɛnd/", "tags": ["US"]}, "#
                + #"{"ipa": "/dɪˈfɪnd/", "tags": ["US", "pin-pen-merger"]}"#
        )
        #expect(defend.ipa == ["/dɪˈfɛnd/"])
        let men = try Self.chosen(
            #"{"ipa": "/mɛn/"}, {"ipa": "/mɪn/", "tags": ["pin-pen-merger"]}"#)
        #expect(men.ipa == ["/mɛn/"])
        let onlyMerged = try Self.chosen(#"{"ipa": "/mɪn/", "tags": ["pin-pen-merger"]}"#)
        #expect(onlyMerged.reasons == ["other accents only (A-7)"])
    }

    @Test
    internal func `D-218 a note on a US-tagged sound is its usage, and topics are ignored`() throws
    {
        let result = WiktionarySelection.choose(
            try Self.entry(
                #"{"ipa": "/mɪˈlɑn/", "note": "in Italy", "topics": ["cities"], "#
                    + #""tags": ["General-American"]}, "#
                    + #"{"ipa": "/ˈmaɪlən/", "tags": ["General-American"]}"#
            ),
            location: "Milan"
        )
        #expect(result.sounds.map(\.usage) == ["in Italy", nil])
    }

    @Test
    internal func `D-218 a note that only names General American is no note`() throws {
        let lead = try Self.chosen(
            #"{"note": "Received Pronunciation, General American, CA]", "ipa": "/lɛd/"}, "#
                + #"{"tags": ["Australia", "New-Zealand"], "ipa": "/led/"}"#
        )
        #expect(lead.ipa == ["/lɛd/"])
        let noted = try Self.chosen(#"{"note": "General American, /æ/ raising", "ipa": "/x/"}"#)
        #expect(noted.ipa.isEmpty)
    }

    @Test
    internal func `D-232 a merger tag beside another tag is no other accent`() throws {
        let monitor = try Self.chosen(
            #"{"ipa": "/ˈmɑ.nɪ.tɚ/", "#
                + #""tags": ["Atlantic-Canada", "General-American", "cot-caught-merger"]}"#)
        #expect(monitor.ipa == ["/ˈmɑ.nɪ.tɚ/"])
        let onlyMergers = try Self.chosen(
            #"{"ipa": "/kɑt/", "tags": ["US", "cot-caught-merger", "pin-pen-merger"]}"#)
        #expect(onlyMergers.ipa.isEmpty)
    }

    @Test
    internal func `D-232 a note that only names accent features is no usage`() throws {
        let result = WiktionarySelection.choose(
            try Self.entry(
                #"{"ipa": "/əˈbɹɔd/", "note": "without the cot–caught merger", "#
                    + #""tags": ["US"]}, "#
                    + #"{"ipa": "/ˈæk.tɚ/", "note": "rhotic; without /æ/ raising before /ɡ/", "#
                    + #""tags": ["US"]}, "#
                    + #"{"ipa": "/ˈɛɹiəl/", "note": "Mary–marry–merry merger, General American", "#
                    + #""tags": ["US"]}, "#
                    + #"{"ipa": "/ækˈtɪv.ə.ti/", "note": "weak vowel merger", "tags": ["US"]}, "#
                    + #"{"ipa": "/ˈwɔtɚ/", "note": "rhotic; t-flapping", "tags": ["US"]}, "#
                    + #"{"ipa": "/ˈwɔɾɚ/", "note": "Northern US or with the cot–caught merger", "#
                    + #""tags": ["US"]}, "#
                    + #"{"ipa": "/stɹɔŋ/", "note": "strong form", "tags": ["US"]}"#
            ),
            location: "test"
        )
        #expect(
            result.sounds.map(\.usage) == [
                nil, nil, nil, nil, nil, "Northern US or with the cot–caught merger", "strong form",
            ])
    }

    @Test
    internal func `D-217 an entry with any US-tagged sound never falls back to untagged ones`()
        throws
    {
        let qualified = try Self.chosen(
            #"{"ipa": "/ˈæməˌtɔɹi/", "tags": ["US", "dated"]}, {"ipa": "/ˈæ.məˌtɔː.ɹi/"}"#)
        #expect(qualified.ipa.isEmpty)
        #expect(
            qualified.reasons == [
                "skipped qualifier dated (D-140)",
                "US-tagged ones skipped, untagged not taken (D-217)",
            ])
        let bracketed = try Self.chosen(
            #"{"ipa": "[ˈkʰɑkəs]", "tags": ["US"]}, {"ipa": "/ˈkɒk.əs/"}"#)
        #expect(bracketed.ipa.isEmpty)
    }

    @Test
    internal func `REQ-IMP-2 of /…/ […] the slashed part is read; others are logged`() throws {
        let chance = try Self.chosen(#"{"ipa": "/t͡ʃæns/ [t͡ʃʰæns]", "tags": ["US"]}"#)
        #expect(chance.ipa == ["/t͡ʃæns/"])
        let unclosed = try Self.chosen(#"{"ipa": "/ˈæktɪvəbl"}"#)
        #expect(unclosed.ipa.isEmpty)
        #expect(unclosed.reasons == ["malformed transcription (R2-28)"])
        let twoSlashed = try Self.chosen(#"{"ipa": "/kæt/ (US)"}"#)
        #expect(twoSlashed.reasons == ["malformed transcription (R2-28)"])
    }

    @Test
    internal func `D-140 raw tags are classified as tags are`() throws {
        let unknown = try Self.chosen(#"{"ipa": "/kæt/", "raw_tags": ["Mars"]}"#)
        #expect(unknown.reasons == ["unknown tag Mars"])
        let cantonese = try Self.chosen(
            #"{"ipa": "/kæt/", "raw_tags": ["Standard-Cantonese", "Hong Kong"]}"#)
        #expect(cantonese.reasons == ["other accents only (A-7)"])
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
    internal func `D-361 a note with D-140's own words skips the sound and is logged`() throws {
        let result = try Self.chosen(
            #"{"ipa": "/ˈlaɪˌbɛɹi/", "note": "nonstandard, often stigmatized", "tags": ["US"]}, "#
                + #"{"ipa": "/ˈkjupɑn/", "note": "hypercorrection", "tags": ["US"]}, "#
                + #"{"ipa": "/ˈpæstɚəl/", "note": "non-standard but common", "tags": ["US"]}, "#
                + #"{"ipa": "/ˈjɛlɚ/", "note": "dated, uncommon, folk speech", "tags": ["US"]}, "#
                + #"{"ipa": "/ˈθɝɾi/", "note": "Early Modern English", "tags": ["US"]}, "#
                + #"{"ipa": "/ˈlaɪbɹɛɹi/", "tags": ["US"]}"#
        )
        #expect(result.ipa == ["/ˈlaɪbɹɛɹi/"])
        #expect(
            result.reasons == [
                "skipped qualifier nonstandard (D-140)",
                "skipped qualifier hypercorrection (D-140)",
                "skipped qualifier non-standard (D-140)", "skipped qualifier dated (D-140)",
                "skipped qualifier early modern english (D-140)",
            ])
    }

    @Test
    internal func `D-361 a note naming a US region or other words stays a usage`() throws {
        let result = WiktionarySelection.choose(
            try Self.entry(
                #"{"ipa": "/ˈjɛlə/", "note": "Southern US, folk speech", "tags": ["US"]}, "#
                    + #"{"ipa": "/ˈjɛloʊ/", "note": "nearly modern; updated", "tags": ["US"]}"#
            ),
            location: "yellow"
        )
        #expect(
            result.sounds.map(\.usage) == ["Southern US, folk speech", "nearly modern; updated"])
        #expect(result.rejects.isEmpty)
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
