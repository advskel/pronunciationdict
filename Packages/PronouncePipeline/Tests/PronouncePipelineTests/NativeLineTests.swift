import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the review's list `natives`, Wikidata's native spellings (REQ-REV-16).
internal struct NativeLineTests {
    /// The line of *Rizwan* with a spelling that is another name's.
    private static let line = NativeLine(
        name: "Rizwan",
        forms: [
            NativeSubject(language: "ur", written: "رضوان"),
            NativeSubject(language: "ur", written: "راجہ"),
        ]
    )

    /// What one reviewer said of it: the second spelling is wrong.
    private static let answer = NativeAnswer(name: "Rizwan", forms: line.forms, wrong: [1])

    /// An entry with an American sound and native spellings.
    ///
    /// - Parameters:
    ///   - spelling: The name.
    ///   - forms: Each spelling with its language and sources.
    /// - Returns: The entry.
    /// - Throws: An error for an entry that breaks a rule.
    private static func entry(
        _ spelling: String, _ forms: [(form: NativeSubject, sources: [SourceCode])]
    ) throws -> Entry {
        let native = try forms.map { form in
            try Pronunciation(
                ipa: "",
                language: try #require(LanguageTag(form.form.language)),
                label: .original,
                sources: form.sources,
                confidence: 0.5,
                reviewed: true,
                written: NativeSpelling(form.form.written)
            )
        }
        let american = try Pronunciation(
            ipa: "tɛst",
            language: .americanEnglish,
            label: .american,
            sources: [PipelineConstants.voa],
            confidence: 0.5,
            reviewed: true
        )
        return try Entry(
            spelling: spelling, kind: .name, pronunciations: [american] + native)
    }

    @Test
    internal func `REQ-REV-16 a line numbers each spelling with its language`() {
        #expect(Self.line.line(number: 3) == "3 | Rizwan | a Urdu رضوان | b Urdu راجہ")
        let chinese = NativeSubject(language: "zh", written: "韦", traditional: "韋")
        #expect(chinese.text == "Chinese 韦 (韋)")
    }

    @Test
    internal func `REQ-REV-16 an answer names the wrong ones, or none`() {
        #expect(NativeAnswerLine.read("3|0") == NativeAnswerLine(number: 3, wrong: []))
        #expect(NativeAnswerLine.read("3|a,b") == NativeAnswerLine(number: 3, wrong: [0, 1]))
        #expect(NativeAnswerLine.read("3|x") == nil)
        #expect(NativeAnswerLine.read("3|a,a") == nil)
        #expect(NativeAnswerLine.read("3") == nil)
        guard case .kept(let kept) = Self.line.verdict(on: NativeAnswerLine(number: 1, wrong: [1]))
        else {
            Issue.record("the answer is not kept")
            return
        }
        #expect(kept == Self.answer)
        guard case .failed = Self.line.verdict(on: NativeAnswerLine(number: 1, wrong: [2])) else {
            Issue.record("a letter of no spelling is no answer")
            return
        }
    }

    @Test
    internal func `REQ-REV-16 a spelling goes only when a second reviewer finds it wrong too`()
        throws
    {
        let answers = NativeAnswers(answers: [Self.answer])
        let proposal = try #require(answers.doubted { _ in 0 }.values.first)
        #expect(proposal.about.contains("راجہ"))
        #expect(answers.struckOut(by: .empty).isEmpty)
        #expect(answers.struckOut(by: LookAnswers(agreed: [proposal.identity: false])).isEmpty)
        let struck = answers.struckOut(by: LookAnswers(agreed: [proposal.identity: true]))
        #expect(struck == [Self.line.forms[1].identity(of: "rizwan")])

        let record = try Record(
            spelling: "Rizwan",
            kind: .name,
            pronunciations: try Self.line.forms.map { form in
                RecordPronunciation(
                    ipa: "",
                    language: try #require(LanguageTag(form.language)),
                    label: .original,
                    written: NativeSpelling(form.written))
            })
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.reviewed.natives = answers
        merger.reviewed.looks = LookAnswers(agreed: [proposal.identity: true])
        let result = try merger.merge([
            try MergeFixture.name("voa", "Rizwan", ["ˈɹɪzwɑn"]),
            MergeFixture.make("wikidata", record),
        ])
        let entry = try #require(MergeFixture.entry(result, "Rizwan", .name))
        #expect(entry.pronunciations.compactMap(\.written?.text) == ["رضوان"])
    }

    @Test
    internal func `REQ-REV-16 only what Wikidata alone gives is asked, and not twice`() throws {
        let wikidata = PipelineConstants.wikidata
        let wiktionary = PipelineConstants.wiktionary
        let entries = try [
            Self.entry(
                "Rizwan",
                [
                    (NativeSubject(language: "ur", written: "رضوان", traditional: nil), [wikidata]),
                    (NativeSubject(language: "ur", written: "راجہ", traditional: nil), [wikidata]),
                ]),
            Self.entry(
                "Sato",
                [
                    (
                        NativeSubject(language: "ja", written: "佐藤", traditional: nil),
                        [wiktionary, wikidata]
                    )
                ]),
            Self.entry(
                "Kimura",
                [
                    (
                        NativeSubject(language: "ja", written: "木村", traditional: nil),
                        [wiktionary, wikidata]
                    )
                ]),
            Self.entry(
                "Ono",
                [(NativeSubject(language: "ja", written: "小野", traditional: nil), [wiktionary])]),
        ]
        let review = NativeReview(
            entries: entries, answers: .empty, looks: .empty, popularity: [:])
        #expect(review.lines == [Self.line])
        #expect(
            review.controls.filter { $0.expected?.isEmpty == true }.map(\.name) == [
                "Sato", "Kimura",
            ])
        let planted = review.controls.filter { $0.expected == [0] }
        #expect(planted.map(\.name) == ["Kimura", "Sato"])
        #expect(planted.map { $0.forms.map(\.written) } == [["佐藤"], ["木村"]])
        let answered = NativeReview(
            entries: entries,
            answers: NativeAnswers(answers: [Self.answer]),
            looks: .empty,
            popularity: [:]
        )
        #expect(answered.lines.isEmpty)
        #expect(answered.proposals.count == 1)
    }

    @Test
    internal func `REQ-REV-11 a hidden line is right with the planted spelling alone`() {
        let hidden = NativeLine(name: "Sato", forms: Self.line.forms, expected: [1])
        guard case .right = hidden.verdict(on: NativeAnswerLine(number: 1, wrong: [1])),
            case .wrong = hidden.verdict(on: NativeAnswerLine(number: 1, wrong: []))
        else {
            Issue.record("the hidden line is misjudged")
            return
        }
    }
}
