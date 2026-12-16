import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of how a Wiktionary pronunciation of part of a phrase is told apart (D-200).
internal struct WiktionaryPhraseTests {
    /// Whether a transcription is read as only part of a headword.
    ///
    /// - Parameters:
    ///   - ipa: The transcription, between slashes.
    ///   - headword: The headword.
    /// - Returns: True when its first reading is partial.
    /// - Throws: `NotationError` when the reader refuses it.
    private static func isPartial(_ ipa: String, of headword: String) throws -> Bool {
        let reading = try #require(try GeneralIPAReader.readings(of: ipa).first)
        return WiktionaryPhrase.isPartial(reading, of: headword)
    }

    @Test
    internal func `D-200 one word of a phrase, two syllables short, is partial`() throws {
        #expect(try Self.isPartial("/ˈmɛlɪtəs/", of: "diabetes mellitus"))
        #expect(try Self.isPartial("/ˈtɛmpɹətʃɚ/", of: "absolute temperature"))
    }

    @Test
    internal func `D-200 a word that cannot begin the phrase's first word is partial`() throws {
        // paɪˈpɛt is short by more, and its p cannot begin "absorption" either.
        #expect(try Self.isPartial("/ˈleɪɚ/", of: "absciss layer"))
        #expect(try Self.isPartial("/paɪˈpɛt/", of: "absorption pipette"))
    }

    @Test
    internal func `D-200 a phrase said as one word, or with every word, is kept`() throws {
        #expect(try !Self.isPartial("/ˈaɪskɹim/", of: "ice cream"))
        #expect(try !Self.isPartial("/ˌdaɪəˈbitiz ˌmɛlɪtəs/", of: "diabetes mellitus"))
        #expect(try !Self.isPartial("/ˈmɛlɪtəs/", of: "mellitus"))
    }

    @Test
    internal func `D-233 a silent final e is no vowel-letter group`() throws {
        #expect(try !Self.isPartial("/ˈhɔɹsɹeɪs/", of: "horse race"))
        #expect(try !Self.isPartial("/ˈaɪseɪdʒ/", of: "ice age"))
        #expect(try !Self.isPartial("/ˈpisəvˌkeɪk/", of: "piece of cake"))
        #expect(WiktionaryPhrase.spokenVowelGroups("horse") == 1)
        #expect(WiktionaryPhrase.spokenVowelGroups("the") == 1)
        #expect(WiktionaryPhrase.spokenVowelGroups("free") == 1)
        #expect(try Self.isPartial("/ˈmɛlɪtəs/", of: "diabetes mellitus"))
    }
}
