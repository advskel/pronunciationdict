import PronounceFlow
import PronounceKit
import Testing

@testable import PronouncePipeline

/// The tests of the accepted answers about native spellings, `data/review/natives-*.jsonl`
/// (REQ-REV-16, R8-23).
internal struct NativeDataTests {
    /// Whether a spelling asked about is a native form that an entry can have: its language is
    /// one that has a name, and its texts keep the rules of REQ-ENT-10.
    ///
    /// - Parameter form: The spelling and its language.
    /// - Returns: True when it is.
    private static func isNativeForm(_ form: NativeSubject) -> Bool {
        guard let language = LanguageTag(form.language),
            LanguageNames.knownName(of: language) != nil
        else {
            return false
        }
        let written = NativeSpelling(form.written, traditional: form.traditional)
        let pronunciation = try? Pronunciation(
            ipa: "",
            language: language,
            label: .original,
            sources: [PipelineConstants.wikidata],
            confidence: 0.5,
            written: written)
        return pronunciation != nil
    }

    @Test
    internal func `REQ-REV-16 every accepted answer about native spellings keeps the rules`() throws
    {
        var seen: Set<String> = []
        let chunks: [(name: String, answers: [NativeAnswer])] = try ReviewDataTests.chunks(
            of: .natives)
        #expect(!chunks.isEmpty)
        for chunk in chunks {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.name)"
                #expect(!answer.forms.isEmpty && !answer.name.isEmpty, "\(place)")
                #expect(answer.forms.count <= NativeLine.letters.count, "\(place)")
                for form in answer.forms {
                    // One answer for each spelling asked, the language that names it.
                    #expect(
                        seen.insert(form.identity(of: answer.name)).inserted,
                        "\(place): \(form.written) is given twice")
                    #expect(Self.isNativeForm(form), "\(place): \(form.text)")
                }
                // The wrong ones are some of the line's own, each once.
                #expect(
                    answer.wrong.allSatisfy(answer.forms.indices.contains)
                        && Set(answer.wrong).count == answer.wrong.count,
                    "\(place): wrong is \(answer.wrong)")
            }
        }
    }
}
