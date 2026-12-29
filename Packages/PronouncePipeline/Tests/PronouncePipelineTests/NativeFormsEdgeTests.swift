import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the edges of how the merge settles an entry's native forms (REQ-MRG-13, D-472, D-474,
/// R8-24).
internal struct NativeFormsEdgeTests {
    /// One native form of a test: its language, its spelling, the traditional one, and its sound.
    private struct Form {
        /// The language's code.
        let code: String

        /// The spelling, if any.
        var written: String?

        /// The spelling in traditional characters, if any.
        var traditional: String?

        /// The sound, or no text.
        var ipa = ""
    }

    /// Makes a record of a name with an American pronunciation and native forms.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - ipa: The American pronunciations.
    ///   - forms: The native forms.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    private static func record(
        _ source: String, _ spelling: String, _ ipa: [String], _ forms: [Form]
    ) throws -> SourcedRecord {
        let natives = try forms.map { form in
            RecordPronunciation(
                ipa: form.ipa,
                language: try #require(LanguageTag(form.code)),
                label: .original,
                written: form.written.map { NativeSpelling($0, traditional: form.traditional) }
            )
        }
        return MergeFixture.make(
            source,
            try Record(
                spelling: spelling,
                kind: .name,
                pronunciations: ipa.map { RecordPronunciation(ipa: $0) } + natives
            ))
    }

    /// An entry's native forms, each as its language, spelling, traditional spelling, and sound.
    ///
    /// - Parameters:
    ///   - records: The records of one spelling.
    ///   - spelling: The spelling.
    /// - Returns: The forms, in the entry's order.
    /// - Throws: An error when the merge fails or makes no such entry.
    private static func forms(_ records: [SourcedRecord], _ spelling: String) throws -> [String] {
        let entry = try #require(
            MergeFixture.entry(try MergeFixture.merge(records), spelling, .name))
        return entry.pronunciations.filter { !$0.language.isAmericanEnglish }.map { form in
            [
                form.language.code, form.written?.text ?? "-", form.written?.traditional ?? "-",
                form.ipa,
            ].joined(separator: " ").trimmingCharacters(in: .whitespaces)
        }
    }

    @Test
    internal func `D-472 a sound takes a spelling only where its language has just one`() throws {
        let sound = try Self.record(
            "wikipedia", "Takahashi", ["tɑkɑˈhɑʃi"], [Form(code: "ja", ipa: "ta̠ka̠ha̠ɕi")])
        let one = try Self.record("wikidata", "Takahashi", [], [Form(code: "ja", written: "高橋")])
        #expect(try Self.forms([sound, one], "Takahashi") == ["ja 高橋 - ta̠ka̠ha̠ɕi"])
        // Two spellings: the sound cannot tell which is its own.
        let two = try Self.record(
            "wikidata",
            "Takahashi",
            [],
            [Form(code: "ja", written: "高橋"), Form(code: "ja", written: "髙橋")])
        let forms = try Self.forms([sound, two], "Takahashi")
        #expect(forms.contains("ja - - ta̠ka̠ha̠ɕi"))
        #expect(!forms.contains("ja 高橋 - ta̠ka̠ha̠ɕi") && !forms.contains("ja 髙橋 - ta̠ka̠ha̠ɕi"))
    }

    @Test
    internal func `D-474 a writing that Wikidata leaves out is dropped where it counts some`()
        throws
    {
        let wikipedia = try Self.record(
            "wikipedia", "Wei", ["weɪ"], [Form(code: "zh", written: "魏", ipa: "weɪ̯˧˥")])
        let wikidata = try Self.record(
            "wikidata", "Wei", [], [Form(code: "zh", written: "韦", traditional: "韋")])
        let forms = try Self.forms([wikipedia, wikidata], "Wei")
        #expect(forms.contains { $0.hasPrefix("zh 韦") })
        #expect(!forms.contains { $0.hasPrefix("zh 魏") })
        // Where Wikidata counts none of them, every writing stays.
        #expect(try Self.forms([wikipedia], "Wei").contains { $0.hasPrefix("zh 魏") })
    }
}
