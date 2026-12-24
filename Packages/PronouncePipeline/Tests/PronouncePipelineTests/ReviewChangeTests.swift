import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the changes that R7 found made wrongly: two meanings that go, a sound put first, the
/// words of an explainer, and a name that is added (REQ-REV-10, REQ-REV-12, REQ-REV-13).
internal struct ReviewChangeTests {
    @Test
    internal func `REQ-REV-10 two meanings that go are two questions`() throws {
        // Both are told in the same words, so only their places tell the questions apart.
        let entries = [
            try SpellingReviewFixture.entry("Agon", .word, [("ˈæɡɑn", ["cmudict"])]),
            try SpellingReviewFixture.entry("Agon", .title, [("ˈæɡɑn", ["wikipedia"])]),
            try SpellingReviewFixture.entry("agon", .title, [("əˈɡɑn", ["wikipedia"])]),
        ]
        let gone = { (kinds: [EntryKind]) in
            try SpellingReviewFixture.accepted(to: entries) { question in
                let numbers = question.meanings.indices.filter { index in
                    kinds.contains { $0.code == question.meanings[index].kind }
                }
                let fixes = numbers.map { #"{"m": \#($0 + 1), "gone": true}"# }
                return #""fix": [\#(fixes.joined(separator: ", "))]"#
            }
        }
        let both = SpellingReviewFixture.apply(entries, answers: [try gone([.title])])
        #expect(Set(both.proposals.map(\.identity)).count == 2)
        // One alone is asked about as it always was.
        let one = SpellingReviewFixture.apply(entries, answers: [try gone([.word])])
        let question = SpellingReviewFixture.spelling(entries).question
        #expect(one.proposals.map(\.basis) == [question.fingerprint])
    }

    @Test
    internal func `REQ-MRG-7 a sound put first stands before the original-language one`() throws {
        // *Gijón* has its Spanish pronunciation, and *Gijon* the one that Americans use.
        let original = try Entry(
            spelling: "Gijón",
            kind: .place,
            pronunciations: [
                try Pronunciation(
                    ipa: "hiˈhoʊn",
                    language: .americanEnglish,
                    label: .american,
                    sources: [SourceCode(rawValue: "wikipedia")],
                    confidence: 1,
                    note: "noun"),
                try Pronunciation(
                    ipa: "xiˈxon",
                    language: try #require(LanguageTag("es")),
                    label: .original,
                    sources: [SourceCode(rawValue: "wikipedia")],
                    confidence: 1),
            ])
        let name = try SpellingReviewFixture.entry("Gijon", .name, [("ɡiˈhoʊn", ["cmudict"])])
        let entries = [original, name]
        let answer = try SpellingReviewFixture.accepted(to: entries) { question in
            let place = try SpellingReviewFixture.number(of: .place, in: question)
            let letter = try SpellingReviewFixture.letter(of: "ɡiˈhoʊn", in: question)
            return #""say": {"\#(place)": "\#(letter)"}"#
        }
        let outcome = SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true)
        let place = try #require(outcome.entries.first { $0.kind == .place })
        #expect(place.pronunciations.map(\.ipa) == ["ɡiˈhoʊn", "hiˈhoʊn", "xiˈxon"])
        #expect(place.pronunciations.map(\.label) == [.american, .american, .original])
    }

    @Test
    internal func `REQ-REV-13 the marks of a quotation are not part of an explainer`() {
        #expect(SpellingRules.unquoted("\"to speak to\"") == "to speak to")
        #expect(SpellingRules.unquoted("\u{201C}a thing\u{201D}") == "a thing")
        #expect(SpellingRules.unquoted("to speak to") == "to speak to")
        #expect(SpellingRules.unquoted("\"a\" or \"an\"") == "\"a\" or \"an\"")
        #expect(SpellingRules.unquoted("say \"no\"") == "say \"no\"")
        #expect(SpellingRules.unquoted("\"") == "\"" && SpellingRules.unquoted("\"\"") == "\"\"")
    }

    @Test
    internal func `D-452 a name that is added stands before the people who have it`() throws {
        let entries = [
            try SpellingReviewFixture.entry(
                "Frey", .person, [("fɹaɪ", ["wikipedia"])], context: "Glenn Frey", detail: nil),
            try SpellingReviewFixture.entry(
                "Frey", .person, [("fɹeɪ", ["wikipedia"])], context: "James Frey", detail: nil),
        ]
        let addition = #""add": [{"kind": "name", "detail": "surname", "ipa": "fɹaɪ"}]"#
        let answer = try SpellingReviewFixture.accepted(to: entries) { _ in addition }
        let outcome = SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true)
        #expect(outcome.entries.map(\.context) == ["", "James Frey", "Glenn Frey"])
        #expect(outcome.entries.first?.kind == .name)
        // An order that the answer gives stays as it is, the name behind it.
        let ordered = try SpellingReviewFixture.accepted(to: entries) { question in
            let glenn = try #require(question.meanings.firstIndex { $0.context == "Glenn Frey" })
            return #""order": [\#(glenn + 1)], "# + addition
        }
        #expect(
            SpellingReviewFixture.apply(entries, answers: [ordered], agreeing: true)
                .entries.map(\.kind) == [.person, .person, .name])
    }
}
