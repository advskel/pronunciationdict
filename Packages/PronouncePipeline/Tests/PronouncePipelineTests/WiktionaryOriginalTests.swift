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

    @Test
    internal func `A-8 a source word's transcription is the original`() {
        guard
            case .found(let ipa, let language, let spelling) = Self.outcome(
                language: "it", ipa: "/ˈɲɔk.ki/")
        else {
            Issue.record("no original found")
            return
        }
        #expect(ipa.text == "ˈɲɔk.ki" && language.code == "it")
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
}
