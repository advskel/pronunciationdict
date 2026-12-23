import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of a line of the review's list `order` and of its answers (REQ-REV-5, REQ-REV-6,
/// REQ-REV-13).
internal struct OrderLineTests {
    /// The definitions of *address*.
    private static let definitions = WordDefinitions([
        "address": [
            WordDefinition(part: "noun", gloss: "The place where one lives | a house"),
            WordDefinition(part: "verb", gloss: "To speak to"),
            WordDefinition(part: "noun", gloss: String(repeating: "x", count: 200)),
        ]
    ])

    /// The entries of *address*, split by its senses.
    ///
    /// - Returns: The entries.
    /// - Throws: `EntryError`.
    private static func address() throws -> [Entry] {
        [
            try SpellingReviewFixture.use(
                "address",
                [("əˈdɹɛs", ["cmudict"])],
                detail: nil,
                sense: [.verb]),
            try SpellingReviewFixture.use(
                "address",
                [("ˈædɹɛs", ["cmudict"])],
                detail: nil,
                sense: [.noun]),
        ]
    }

    @Test
    internal func `REQ-REV-5 a line tells the sounds and the meanings as the app names them`()
        throws
    {
        let question = SpellingReviewFixture.spelling(try SpellingReviewFixture.koch()).question
        let line = OrderLine(question: question).line(number: 7)
        #expect(line.hasPrefix("7 | koch | sounds: a /"))
        #expect(!line.contains("\n"))
        let person = try SpellingReviewFixture.number(of: .person, in: question)
        let own = try SpellingReviewFixture.letter(of: "kɑtʃ", in: question)
        #expect(line.contains("| \(person) Person · Ed Koch · American politician (\(own))"))
        #expect(line.contains("Science · Bird (AI) ("))
        #expect(line.contains("Name · surname ("))
    }

    @Test
    internal func `REQ-REV-5 a line does not tell which meaning or sound is first today`() throws {
        let entries = try SpellingReviewFixture.koch()
        let question = SpellingReviewFixture.spelling(entries).question
        let turned = SpellingReviewFixture.spelling([entries[1], entries[0], entries[2]])
        // The seed is the spelling's, and the letters of a meaning are in the alphabet's order.
        #expect(turned.group.fingerprint == question.fingerprint)
        for meaning in question.meanings {
            #expect(meaning.sounds == meaning.sounds.sorted())
        }
        #expect(Set(question.meanings.map(\.place)) == [1, 2, 3])
    }

    @Test
    internal func `P-REV-7 a line lists the first twenty meanings and counts the others`() throws {
        let entries = try (10..<35).map { number in
            try SpellingReviewFixture.entry(
                "Lima",
                .place,
                [("ˈlimə", ["wikipedia"])],
                context: "Lima, Country \(number)",
                detail: "City")
        }
        let question = SpellingReviewFixture.spelling(entries).question
        #expect(question.meanings.count == PipelineConstants.reviewMeanings)
        #expect(OrderLine(question: question).line(number: 1).hasSuffix("| and 5 more"))
    }

    @Test
    internal func `REQ-REV-5 the fingerprint leaves out descriptions and today's order`() throws {
        let entries = try SpellingReviewFixture.koch()
        let print = SpellingReviewFixture.spelling(entries).group.fingerprint
        #expect(print.count == PipelineConstants.fingerprintDigits)
        var changed = entries
        changed[1] = try entries[1].with(detail: "Mayor", isDetailFromAI: false)
        #expect(SpellingReviewFixture.spelling(changed).group.fingerprint == print)
        changed[1] = try SpellingReviewFixture.entry(
            "Koch",
            .person,
            [("koʊk", ["wikipedia"])],
            context: "Ed Koch",
            detail: nil)
        #expect(SpellingReviewFixture.spelling(changed).group.fingerprint != print)
        #expect(SpellingReviewFixture.spelling([entries[0]]).group.fingerprint != print)
    }

    @Test
    internal func `REQ-REV-6 an answer is kept by places and IPA`() throws {
        let question = SpellingReviewFixture.spelling(try SpellingReviewFixture.koch()).question
        let name = try SpellingReviewFixture.number(of: .name, in: question)
        let person = try SpellingReviewFixture.number(of: .person, in: question)
        let science = try SpellingReviewFixture.number(of: .science, in: question)
        let sound = try SpellingReviewFixture.letter(of: "koʊk", in: question)
        let kept = try #require(
            try SpellingReviewFixture.kept(
                """
                "order": [\(name), \(person)], "say": {"\(name)": "\(sound)"}, \
                "fix": [{"m": \(science), "gone": true}], "doubt": ["\(sound)"], \
                "add": [{"kind": "brand", "detail": "Oil company", "ipa": "/kˈoʊk/"}]
                """,
                for: question))
        #expect(kept.key == "koch")
        #expect(kept.fingerprint == question.fingerprint)
        #expect(
            kept.order == [question.meanings[name - 1].place, question.meanings[person - 1].place])
        #expect(kept.sounds == [String(question.meanings[name - 1].place): "koʊk"])
        #expect(kept.fixes.map(\.isGone) == [true])
        #expect(kept.doubts == ["koʊk"])
        #expect(kept.additions.map(\.ipa) == ["koʊk"])
        // What it says survives the file.
        let text = CategoryLines.text(of: [kept])
        #expect(!text.contains("\"use\"") && !text.contains("\"ipa\":null"))
        #expect(try JSONDecoder().decode(SpellingAnswer.self, from: Data(text.utf8)) == kept)
    }

    @Test(arguments: [
        #""order": [9]"#, #""order": [1, 1]"#, #""order": [1, 2, 3, 1]"#,
        #""order": [1], "say": {"1": "z"}"#, #""order": [1], "say": {"x": "a"}"#,
        #""order": [1], "doubt": ["?"]"#, #""order": [1], "fix": [{"m": 1, "kind": "thing"}]"#,
        #""order": [1], "fix": [{"m": 1, "kind": "topic"}]"#, #""order": [1], "fix": [{"m": 1}]"#,
        #""order": [1], "fix": [{"m": 1, "kind": "fiction"}]"#,
        #""order": [1], "fix": [{"m": 1, "kind": "person", "detail": "Singer"}]"#,
        #""order": [1], "fix": [{"m": 1, "gone": true}, {"m": 1, "kind": "word"}]"#,
        #""order": [1], "fix": [{"m": 1, "kind": "place", "detail": " Town"}]"#,
        #""order": [1], "add": [{"kind": "word", "detail": "x", "ipa": "qqq"}]"#,
        #""order": [1], "add": [{"kind": "word", "ipa": "kɑt"}]"#,
        #""order": [1], "add": [{"kind": "person", "detail": "Singer", "ipa": "kɑt"}]"#,
    ])
    internal func `REQ-REV-6 an answer that breaks a rule fails its line`(_ json: String) throws {
        let question = SpellingReviewFixture.spelling(try SpellingReviewFixture.koch()).question
        #expect(try SpellingReviewFixture.kept(json, for: question) == nil)
    }

    @Test
    internal func `REQ-REV-6 a fix that says what is so already changes nothing`() throws {
        let question = SpellingReviewFixture.spelling(try SpellingReviewFixture.koch()).question
        let name = try SpellingReviewFixture.number(of: .name, in: question)
        let json = #""order": [1], "fix": {"m": \#(name), "kind": "name", "detail": "surname"}"#
        #expect(try SpellingReviewFixture.kept(json, for: question)?.fixes.isEmpty == true)
    }

    @Test
    internal func `REQ-REV-13 a split word's line has its definitions and asks for explainers`()
        throws
    {
        let question = SpellingReviewFixture.spelling(
            try Self.address(), popularity: 1, definitions: Self.definitions
        ).question
        let line = OrderLine(question: question).line(number: 1)
        #expect(line.contains("defined as noun: The place where one lives / a house; xxx"))
        #expect(line.hasSuffix("….\u{20}verb: To speak to"))
        let noun = try #require(question.meanings.firstIndex { $0.sense == ["noun"] }) + 1
        let verb = 3 - noun
        #expect(line.contains("\(noun) Word · noun ("))
        let place = String(question.meanings[noun - 1].place)
        let whole =
            #""order": [\#(noun)], "use": {"\#(noun)": "a home", "\#(verb)": "to speak to"}"#
        #expect(try SpellingReviewFixture.kept(whole, for: question)?.uses[place] == "a home")
        // A use may go without one, and an answer that cannot tell gives no order.
        let partly = try SpellingReviewFixture.kept(
            #""use": {"\#(noun)": "a home"}"#, for: question)
        #expect(partly?.uses == [place: "a home"])
        #expect(partly?.order.isEmpty == true)
        for wrong in [
            #""order": [1], "use": {"1": "the same", "2": "the same"}"#,
            #""order": [1], "use": {"1": "a (home)", "2": "to speak"}"#,
            #""order": [1], "use": {"1": "a home that is much too long for a card", "2": "x"}"#,
        ] {
            #expect(try SpellingReviewFixture.kept(wrong, for: question) == nil, "\(wrong)")
        }
    }

    @Test
    internal func `REQ-REV-13 a use that a source describes needs no explainer and gets none`()
        throws
    {
        let bass = [
            try SpellingReviewFixture.use(
                "bass",
                [("beɪs", ["wiktionary"])],
                detail: "sound",
                sense: [.noun]),
            try SpellingReviewFixture.use(
                "bass",
                [("bæs", ["wiktionary"])],
                detail: "fish",
                sense: [.noun]),
        ]
        let question = SpellingReviewFixture.spelling(bass).question
        let kept = try SpellingReviewFixture.kept(
            #""order": [1, 2], "use": {"1": "low notes"}"#, for: question)
        #expect(kept?.uses.isEmpty == true)
    }

    @Test
    internal func `REQ-REV-5 letters go on after z`() {
        #expect([0, 25, 26, 27, 52].map(OrderQuestion.letter) == ["a", "z", "aa", "ab", "ba"])
    }
}
