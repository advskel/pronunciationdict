import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of finding a Wiktionary entry's original-language pronunciation and of its refusals
/// (A-8, D-148 to D-151, D-219).
internal struct WiktionaryOriginalTests {
    /// The outcome for *gnocchi* borrowed from a source word in one language with one
    /// transcription.
    ///
    /// - Parameters:
    ///   - language: The language code of the link and of the source entry.
    ///   - ipa: The source entry's transcription, with its delimiters.
    /// - Returns: The outcome.
    private static func outcome(language: String, ipa: String) -> WiktionaryOriginal.Outcome {
        let link = WiktionaryLink(language: language, word: "gnocchi", romanizations: [])
        let reading = WiktionaryReading(
            spelling: "gnocchi",
            kind: .word,
            partOfSpeech: "noun",
            etymology: 1,
            pronunciations: [],
            link: link
        )
        let target = WiktionaryTarget(language: language, word: "gnocchi")
        return WiktionaryOriginal.find(
            for: CollectedKey(spelling: "gnocchi", kind: .word),
            in: [reading],
            sources: [target: WiktionarySourceWord(ipa: ipa, romanizations: [])]
        )
    }

    /// The reason an outcome was refused.
    ///
    /// - Parameter outcome: The outcome.
    /// - Returns: The reason logged, or nil when it was not refused.
    private static func reason(_ outcome: WiktionaryOriginal.Outcome) -> RejectReason? {
        guard case .refused(let row) = outcome else {
            return nil
        }
        return row.reason
    }

    /// The original of a borrowed Japanese word, whose entries the second pass reads.
    ///
    /// - Parameters:
    ///   - spelling: The English spelling.
    ///   - word: The Japanese word.
    ///   - entries: Its entries, each a romanization and its sounds.
    /// - Returns: The outcome.
    private static func japanese(
        _ spelling: String, _ word: String, _ entries: [(roman: String, sounds: [String])]
    ) -> WiktionaryOriginal.Outcome {
        let target = WiktionaryTarget(language: "ja", word: word)
        var pass = WiktionarySourcePass(targets: [target])
        for entry in entries {
            let sounds = entry.sounds.map { #"{"ipa": "\#($0)"}"# }.joined(separator: ", ")
            pass.read(
                Data(
                    (#"{"forms": [{"form": "\#(entry.roman)", "tags": ["romanization"]}], "#
                        + #""sounds": [\#(sounds)], "word": "\#(word)", "lang": "Japanese", "#
                        + #""lang_code": "ja"}"#).utf8))
        }
        let key = CollectedKey(spelling: spelling, kind: .name)
        let reading = WiktionaryReading(
            spelling: spelling,
            kind: .name,
            partOfSpeech: "name",
            etymology: 1,
            pronunciations: [],
            link: WiktionaryLink(language: "ja", word: word, romanizations: [spelling])
        )
        return WiktionaryOriginal.find(for: key, in: [reading], sources: pass.found)
    }

    @Test
    internal func `A-8 a source word's transcription is the original`() {
        guard
            case .found(let ipa, let language, let spelling) = Self.outcome(
                language: "it", ipa: "/ˈɲɔk.ki/")
        else {
            Issue.record("no original found")
            return
        }
        #expect(ipa?.text == "ˈɲɔk.ki" && language.code == "it")
        #expect(spelling == NativeSpelling("gnocchi"))
    }

    @Test
    internal func `D-151 an original whose IPA is refused is logged with its reason`() {
        let reason = Self.reason(Self.outcome(language: "it", ipa: "/ˈɲɔk|ki/"))
        guard case .originalIPA = reason else {
            Issue.record("not refused for its IPA: \(String(describing: reason))")
            return
        }
    }

    @Test
    internal func `D-219 an original under a code that is not BCP 47 is logged`() {
        #expect(
            Self.reason(Self.outcome(language: "zlw-opl", ipa: "/ˈɡnɔk.ki/"))
                == .nonstandardLanguage("zlw-opl"))
    }

    @Test
    internal func `D-151 an original in English or a private-use language is logged`() {
        #expect(
            Self.reason(Self.outcome(language: "en", ipa: "/ˈnɒki/")) == .originalLanguage("en"))
        // D-366: a private-use language subtag is refused.
        #expect(
            Self.reason(Self.outcome(language: "qaa", ipa: "/ˈnɔki/")) == .originalLanguage("qaa"))
    }

    @Test
    internal func `D-149 a Japanese original is the reading that says the spelling`() {
        let outcome = Self.japanese(
            "Fujimoto", "藤本", [("tōhon", ["[to̞ːhõ̞ɴ]"]), ("Fujimoto", ["[ɸɯ̟ʑimo̞to̞]"])])
        guard case .found(let ipa, _, let spelling) = outcome else {
            Issue.record("no original found")
            return
        }
        #expect(ipa?.text == "ɸɯ̟ʑimo̞to̞")
        #expect(spelling == NativeSpelling("藤本"))
    }

    @Test
    internal func `REQ-ENT-10 a Japanese original without its own reading keeps its spelling`()
        throws
    {
        let outcome = Self.japanese("Taira", "平", [("hira", ["[çiɾa̠]"]), ("Taira", [])])
        guard case .found(let ipa, let language, let spelling) = outcome else {
            Issue.record("no original found")
            return
        }
        #expect(ipa == nil)
        var collector = RecordCollector()
        collector.addOriginal(
            ipa, language: language, written: spelling, spelling: "Taira", kind: .name)
        let form = try #require(collector.records().records.first?.pronunciations.first)
        #expect(form.ipa.isEmpty && form.written == NativeSpelling("平"))
    }
}
