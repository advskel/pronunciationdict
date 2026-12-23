import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the lines of `contexts` and `search` and of how their answers are judged (REQ-REV-9,
/// REQ-REV-11).
internal struct DescriptionLineTests {
    /// A line about Arlberg with two pieces of evidence.
    ///
    /// - Parameter control: The sort of a hidden line, or nil.
    /// - Returns: The line.
    /// - Throws: An error if the entry breaks a rule.
    private static func line(_ control: ContextLine.Control? = nil) throws -> ContextLine {
        ContextLine(
            question: try question(),
            evidence: [
                EvidencePiece(text: "One.", link: "https://en.wikipedia.org/wiki/Arlberg"),
                EvidencePiece(text: "Two.", link: "https://en.wiktionary.org/wiki/Arlberg"),
            ],
            control: control
        )
    }

    /// The question about Arlberg.
    ///
    /// - Returns: The question.
    /// - Throws: An error if the entry breaks a rule.
    private static func question() throws -> DescriptionQuestion {
        let entry = try EvidenceFixture.entry("Arlberg", .place, "Pass in Austria")
        return DescriptionQuestion(try #require(DescribedEntry(entry, popularity: 1)))
    }

    /// The answer kept of an answer to the line; nil when it fails.
    ///
    /// - Parameter text: The answer.
    /// - Returns: What is kept.
    /// - Throws: An error if the text is no answer.
    private static func kept(_ text: String) throws -> DescriptionAnswer? {
        let answers: [ContextAnswerLine] = [try decoded(text)]
        guard case .kept(let kept) = try line().verdict(on: answers[0]) else {
            return nil
        }
        return kept
    }

    /// Reads one JSON line.
    ///
    /// - Parameter text: The line.
    /// - Returns: The value.
    /// - Throws: An error if the text is not one.
    private static func decoded<Value: Decodable>(_ text: String) throws -> Value {
        let root = try TemporaryRoot()
        try root.write(.init(text.utf8), to: "a.jsonl")
        let values: [Value] = try CategoryLines.read(
            root.url.appendingPathComponent("a.jsonl"), path: "a.jsonl")
        return try #require(values.first)
    }

    @Test
    internal func `REQ-REV-9 a line has the description and its numbered evidence`() throws {
        #expect(
            try Self.line().line(number: 7)
                == "7 | Arlberg | place | Pass in Austria | 1 One. | 2 Two.")
        let geralt = try #require(
            DescribedEntry(
                EvidenceFixture.entry("Geralt", .fiction, "Hunter", context: "The Witcher"),
                popularity: 1))
        #expect(
            SearchLine(question: DescriptionQuestion(geralt)).line(number: 1)
                == "1 | Geralt | fiction · The Witcher | Hunter")
    }

    @Test
    internal func `REQ-REV-12 what the review wrote is checked, of a word or a name too`() throws {
        for kind in [EntryKind.word, .name, .place] {
            let written = try EvidenceFixture.entry("Papi", kind, "Daddy, in Spanish")
            #expect(DescribedEntry(written, popularity: 1)?.isFromAI == true, "\(kind)")
        }
        let person = try EvidenceFixture.entry("Papi", .person, "Daddy")
        #expect(DescribedEntry(person, popularity: 1) == nil)
        // What a source says of a word or a name is not asked about, and hides in no chunk.
        #expect(
            DescribedEntry(try EvidenceFixture.article("Papi", .word, "Term"), popularity: 1)
                == nil)
        #expect(
            DescribedEntry(try EvidenceFixture.article("Papi", .place, "Town"), popularity: 1)?
                .isFromAI == false)
    }

    @Test
    internal func `REQ-REV-9 an accepted answer keeps the exact description and the link`() throws {
        let yes = try #require(try Self.kept(#"{"n": 1, "is": "yes", "by": 2}"#))
        #expect(yes.link == "https://en.wiktionary.org/wiki/Arlberg" && yes.said == nil)
        #expect(yes.description == "Pass in Austria" && yes.judgment == .confirmed)
        let corrected = try #require(
            try Self.kept(#"{"n": 1, "is": "no", "to": "Massif in Austria", "by": 1}"#))
        #expect(corrected.correction == "Massif in Austria" && corrected.said == "One.")
        let open = try #require(try Self.kept(#"{"n": 1, "is": "open", "by": 1}"#))
        #expect(open.link == nil && open.correction == nil)
        #expect(
            CategoryLines.text(of: [open])
                == #"{"context":"","description":"Pass in Austria","is":"open","kind":"place","#
                + #""spelling":"Arlberg"}"# + "\n")
    }

    @Test(arguments: [
        #"{"n": 1, "is": "yes"}"#, #"{"n": 1, "is": "yes", "by": 3}"#,
        #"{"n": 1, "is": "yes", "by": 0}"#, #"{"n": 1, "is": "yes", "by": 1, "to": "Massif"}"#,
        #"{"n": 1, "is": "no", "by": 1}"#, #"{"n": 1, "is": "no", "to": "Massif"}"#,
        #"{"n": 1, "is": "no", "by": 1, "to": "Pass in Austria"}"#,
        #"{"n": 1, "is": "no", "by": 1, "to": ""}"#, #"{"n": 1, "is": "no", "by": 1, "to": " A"}"#,
        #"{"n": 1, "is": "no", "by": 1, "to": "A\nB"}"#,
        #"{"n": 1, "is": "no", "by": 1, "to": "A\u200bB"}"#,
        #"{"n": 1, "is": "no", "by": 1, "to": "A | B"}"#,
        #"{"n": 1, "is": "no", "by": 1, "to": "\#(String(repeating: "a", count: 61))"}"#,
        #"{"n": 1, "is": "open", "to": "Massif"}"#,
    ])
    internal func `REQ-REV-9 an answer that breaks a rule fails its line`(_ text: String) throws {
        #expect(try Self.kept(text) == nil)
    }

    @Test
    internal func `REQ-REV-9 a search names an https address, copied whole`() throws {
        let line = SearchLine(question: try Self.question())
        let judged = { (link: String) throws -> DescriptionAnswer? in
            let answer: SearchAnswerLine = try Self.decoded(
                #"{"n": 1, "is": "yes", "by": "\#(link)"}"#)
            guard case .kept(let kept) = line.verdict(on: answer) else {
                return nil
            }
            return kept
        }
        let link = "https://www.example.org/a?b=c"
        #expect(try judged(link)?.link == link)
        for text in [
            "http://example.org/a", "example.org", "https://", "https://localhost",
            "https://example.org/a b", "see https://example.org", "javascript:alert(1)", "",
        ] {
            #expect(try judged(text) == nil, "\(text)")
        }
        let open: SearchAnswerLine = try Self.decoded(#"{"n": 1, "is": "open"}"#)
        guard case .kept(let kept) = line.verdict(on: open) else {
            Issue.record("an open answer is valid")
            return
        }
        #expect(kept?.judgment == .open)
        #expect(!line.isHidden && line.subject == "Arlberg")
    }

    @Test
    internal func `REQ-REV-11 a sourced description must be yes, and a planted one must not`()
        throws
    {
        let answers = [
            #"{"n": 1, "is": "yes", "by": 1}"#, #"{"n": 1, "is": "open"}"#,
            #"{"n": 1, "is": "no", "to": "Massif", "by": 1}"#,
        ]
        var right: [ContextLine.Control: [Bool]] = [:]
        for control in [ContextLine.Control.sourced, .planted] {
            let line = try Self.line(control)
            #expect(line.isHidden && line.hiddenGroup == control.rawValue)
            right[control] = try answers.map { text in
                if case .right = line.verdict(on: try Self.decoded(text)) { true } else { false }
            }
        }
        #expect(right == [.sourced: [true, false, false], .planted: [false, true, true]])
    }
}
