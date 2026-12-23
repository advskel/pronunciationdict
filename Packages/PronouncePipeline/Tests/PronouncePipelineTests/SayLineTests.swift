import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of a line of the review's list `say` and of its answers (REQ-REV-7, REQ-REV-14).
internal struct SayLineTests {
    /// The line about *Quechan*, whose description the AI wrote.
    ///
    /// - Parameter popularity: Its popularity.
    /// - Returns: The line.
    /// - Throws: `EntryError`.
    private static func line(popularity: Int = 1) throws -> SayLine {
        let entry = try SpellingReviewFixture.entry(
            "Quechan",
            .language,
            [("kwəˈtʃɑn", ["generated"])],
            context: "",
            detail: "Native American people (AI)")
        return SayLine(
            question: SpellingReviewFixture.spelling(
                [entry], popularity: popularity, definitions: .empty
            ).question)
    }

    /// What is kept of an answer.
    ///
    /// - Parameters:
    ///   - json: The answer, without its number.
    ///   - line: The line.
    /// - Returns: Whether the answer is valid, and what is saved of it.
    /// - Throws: An error for a line that is no answer.
    private static func kept(_ json: String, for line: SayLine) throws -> (Bool, SpellingAnswer?) {
        let verdict = line.verdict(
            on: try SpellingReviewFixture.answer(#"{"n": 1, "# + json + "}"))
        guard case .kept(let kept) = verdict else {
            return (false, nil)
        }
        return (true, kept)
    }

    @Test
    internal func `REQ-REV-7 a line does not show our pronunciation unless it is asked to`() throws
    {
        let line = try Self.line()
        #expect(
            line.line(number: 3)
                == "3 | Quechan | Language / People · Native American people (AI)")
        #expect(line.showing(true).line(number: 3).hasSuffix(" (AI) | /kwəˈtʃɑn/"))
        #expect(line.showing(true).showing(false) == line)
    }

    @Test
    internal func `REQ-REV-7 an answer is saved only where it differs`() throws {
        let line = try Self.line()
        // The same but for a secondary stress and a weak vowel (REQ-MRG-2).
        let same = try Self.kept(#""ipa": "kwɪˈtʃɑn""#, for: line)
        #expect(same.0 && same.1 == nil)
        let other = try Self.kept(#""ipa": "/ˈkwɛtʃən/""#, for: line)
        #expect(other.1?.ipa == "ˈkwɛtʃən")
        #expect(other.1?.key == "quechan")
        let fixed = try Self.kept(
            #""ipa": "kwəˈtʃɑn", "fix": {"detail": "Yuma people"}"#, for: line)
        var right = ReviewFix(of: 1)
        right.detail = "Yuma people"
        #expect(fixed.1?.ipa == nil)
        #expect(fixed.1?.fixes == [right])
    }

    @Test
    internal func `REQ-REV-7 a pronunciation alone is written in short`() throws {
        let short = try #require(SpellingAnswerLine.read("12|ˈlɛtəs"))
        #expect(short == SpellingAnswerLine.read(#"{"n": 12, "ipa": "ˈlɛtəs"}"#))
        #expect(SpellingAnswerLine.read(" 12 | ˌɹɛd ˈsɑks ")?.ipa == "ˌɹɛd ˈsɑks")
        for none in ["12|", "|ˈlɛtəs", "12", "12|a|b", "twelve|ˈlɛtəs", #"{"ipa": "ˈlɛtəs"}"#] {
            #expect(SpellingAnswerLine.read(none) == nil, "\(none)")
        }
    }

    @Test
    internal func `REQ-REV-7 an answer without IPA fails, but where ours is shown`() throws {
        let line = try Self.line()
        #expect(try !Self.kept(#""add": []"#, for: line).0)
        #expect(try !Self.kept(#""ipa": "kwexxx""#, for: line).0)
        let shown = try Self.kept(#""add": []"#, for: line.showing(true))
        #expect(shown.0 && shown.1 == nil)
    }

    @Test
    internal func `P-REV-8 popular spellings and those the AI described are asked first`() throws {
        let plain = try SpellingReviewFixture.entry("lettuce", .word, [("ˈlɛtəs", ["cmudict"])])
        let isFirst = { (popularity: Int) in
            SayLine(
                question: SpellingReviewFixture.spelling(
                    [plain], popularity: popularity, definitions: .empty
                ).question
            ).isAskedFirst
        }
        #expect(isFirst(75) && !isFirst(74))
        #expect(try Self.line().isAskedFirst)
    }
}
