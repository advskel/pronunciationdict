import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of Wikidata's descriptions of brands (REQ-CAT-1, D-399), and of Wiktionary's
/// small-letter headwords (REQ-CAT-3).
internal struct BrandFactsTests {
    @Test
    internal func `REQ-CAT-1 a brand has Wikidata's description, and a club is an organization`()
        throws
    {
        let answer = #"""
            {"results": {"bindings": [
            {"item": {"value": "Q1"}, "label": {"value": "Läderach AG"}, "n": {"value": "6"},
                "description": {"value": "Swiss chocolate manufacturer"},
                "organization": {"value": "0"}},
            {"item": {"value": "Q2"}, "label": {"value": "AFC Ajax"}, "n": {"value": "106"},
                "description": {"value": "Dutch association football team"},
                "organization": {"value": "3"}},
            {"item": {"value": "Q3"}, "label": {"value": "Laderach"}, "n": {"value": "2"},
                "description": {"value": "surname"}},
            {"item": {"value": "Q4"}, "label": {"value": "Togg"}, "n": {"value": "9"},
                "description": {"value": "company"}}
            ]}}
            """#
        let facts = try BrandFacts.read(Data(answer.utf8), file: "f")
        #expect(
            facts["laderach"]
                == BrandFact(
                    name: "Läderach",
                    category: ListCategory(kind: .brand, detail: "Swiss chocolate manufacturer")))
        #expect(
            facts["afcajax"]?.category
                == ListCategory(kind: .organization, detail: "Dutch association football team"))
        // A description that says only "company" says nothing.
        #expect(facts["togg"]?.category == ListCategory(kind: .brand, detail: nil))
        #expect(BrandFacts.detail("  ") == nil)
        #expect(BrandFacts.detail("a\nb") == nil)
    }

    @Test
    internal func `REQ-CAT-3 an English headword is read from its line without decoding it`() {
        let line =
            #"{"pos": "noun", "derived": [{"word": "texasful"}], "word": "texas", "#
            + #""lang": "English", "lang_code": "en", "synonyms": [{"word": "cabin"}]}"#
        #expect(WiktionaryImporter.englishHeadword(in: Data(line.utf8)) == "texas")
        let other =
            #"{"word": "tejas", "lang": "Spanish", "lang_code": "es", "descendants": "#
            + #"[{"lang": "English", "lang_code": "en", "word": "texas"}]}"#
        #expect(WiktionaryImporter.englishHeadword(in: Data(other.utf8)) == nil)
    }
}
