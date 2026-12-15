import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of how Wiktionary's parts of speech become tags (D-142).
internal struct WiktionaryPartsOfSpeechTests {
    /// An entry of the word *test* with a part of speech and its pronunciations.
    ///
    /// - Parameters:
    ///   - pos: The part of speech.
    ///   - ipa: The pronunciations.
    ///   - kind: The kind.
    /// - Returns: The reading.
    /// - Throws: `IPAError` for an invalid pronunciation.
    private static func reading(
        _ pos: String, _ ipa: [String], kind: EntryKind = .word
    ) throws -> WiktionaryReading {
        WiktionaryReading(
            spelling: "test",
            kind: kind,
            partOfSpeech: pos,
            isFirstEtymology: true,
            pronunciations: try ipa.map { (try AmericanIPA($0), []) },
            link: nil
        )
    }

    @Test
    internal func `D-142 the same sounds for every part of speech give no tags`() throws {
        let tags = WiktionaryPartsOfSpeech.tags(of: [
            try Self.reading("noun", ["ˈfɛðɚ"]), try Self.reading("verb", ["ˈfɛðɚ"]),
        ])
        #expect(tags.isEmpty)
    }

    @Test
    internal func `D-142 sounds that differ by part of speech are tagged with them`() throws {
        let tags = WiktionaryPartsOfSpeech.tags(of: [
            try Self.reading("noun", ["ɹɪˈpit", "ˈɹipit"]),
            try Self.reading("verb", ["ɹɪˈpit"]),
            try Self.reading("phrase", ["ɹɪˈpit"]),
        ])
        #expect(tags["ɹɪˈpit"] == [.noun, .verb])
        #expect(tags["ˈɹipit"] == [.noun])
    }

    @Test
    internal func `D-142 article maps to determiner, and a proper noun gets no tag`() throws {
        let tags = WiktionaryPartsOfSpeech.tags(of: [
            try Self.reading("article", ["ðə"]), try Self.reading("adv", ["ði"]),
        ])
        #expect(tags["ðə"] == [.determiner])
        #expect(tags["ði"] == [.adverb])
        let names = WiktionaryPartsOfSpeech.tags(of: [
            try Self.reading("name", ["ðə"], kind: .name),
            try Self.reading("name", ["ði"], kind: .name),
        ])
        #expect(names.isEmpty)
    }
}
