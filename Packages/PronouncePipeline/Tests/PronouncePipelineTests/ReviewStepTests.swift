import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the merge's last step, which applies the review (REQ-REV-10, REQ-REV-12, D-447).
internal struct ReviewStepTests {
    /// Each entry as "kind context detail: sounds", in `sort` order.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The lines.
    private static func lines(_ entries: [Entry]) -> [String] {
        entries.map { entry in
            let told = [entry.kind.code, entry.context, entry.detail ?? ""]
                .filter { !$0.isEmpty }.joined(separator: " | ")
            return told + (entry.isDetailFromAI ? " (AI)" : "") + ": "
                + entry.pronunciations.map(\.ipa).joined(separator: ", ")
        }
    }

    /// The accepted answer about some entries, made with the numbers and letters of its line.
    ///
    /// - Parameters:
    ///   - entries: The entries.
    ///   - json: What gives the answer, without its number, from the line.
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    private static func answer(
        to entries: [Entry], _ json: (OrderQuestion) throws -> String
    ) throws -> SpellingAnswer {
        let question = SpellingReviewFixture.spelling(entries).question
        return try #require(
            try SpellingReviewFixture.kept(try json(question), for: question))
    }

    /// An answer that puts the person first and gives the name the person's other sound first.
    ///
    /// - Returns: The answer.
    /// - Throws: An error for an answer that fails.
    private static func personFirst() throws -> SpellingAnswer {
        try answer(to: SpellingReviewFixture.koch()) { question in
            let person = try SpellingReviewFixture.number(of: .person, in: question)
            let name = try SpellingReviewFixture.number(of: .name, in: question)
            let sound = try SpellingReviewFixture.letter(of: "koʊk", in: question)
            return #""order": [\#(person), \#(name)], "say": {"\#(name)": "\#(sound)"}"#
        }
    }

    @Test
    internal func `REQ-REV-12 an agreed order takes the places the entries hold`() throws {
        let zebra = try SpellingReviewFixture.entry("zebra", .word, [("ˈzibɹə", ["cmudict"])])
        let koch = try SpellingReviewFixture.koch()
        let entries = [koch[0], zebra, koch[1], koch[2]]
        let outcome = SpellingReviewFixture.apply(
            entries, answers: [try Self.personFirst()], agreeing: true)
        #expect(
            Self.lines(outcome.entries) == [
                "person | Ed Koch | American politician: kɑtʃ", "word: ˈzibɹə",
                "name | surname: koʊk, kɑtʃ", "science | Bird (AI): kɔk",
            ])
        #expect(outcome.entries[2].pronunciations.map(\.label) == [.common, .also])
        #expect(outcome.counts.made == ["orders": 1, "first sounds": 1])
        #expect(outcome.counts.covered == 1)
        #expect(outcome.sayLines.map(\.subject) == ["zebra"])
        #expect(outcome.orderLines.isEmpty && outcome.proposals.isEmpty)
    }

    @Test
    internal func `REQ-FLOW-4 the order holds for a search in small letters and with a capital`()
        throws
    {
        let start = [
            try SpellingReviewFixture.entry("start", .word, [("stɑɹt", ["cmudict"])]),
            try SpellingReviewFixture.entry(
                "Start",
                .title,
                [("stɑɹt", ["wikipedia"])],
                context: "Start (album)",
                detail: nil),
            try SpellingReviewFixture.entry(
                "START",
                .organization,
                [("stɑɹt", ["wikipedia"])],
                context: "START Center",
                detail: nil),
        ]
        let answer = try Self.answer(to: start) { question in
            #""order": [\#(try SpellingReviewFixture.number(of: .organization, in: question))]"#
        }
        let outcome = SpellingReviewFixture.apply(start, answers: [answer], agreeing: true)
        let shown = { (query: String) in
            EntryOrder.places(of: outcome.entries, typed: query)
                .map { outcome.entries[$0].spelling }
        }
        #expect(shown("start") == ["START", "start", "Start"])
        #expect(shown("Start") == ["Start", "START", "start"])
    }

    @Test
    internal func `REQ-REV-10 without a second reviewer nothing changes, and the change is asked`()
        throws
    {
        let koch = try SpellingReviewFixture.koch()
        let outcome = SpellingReviewFixture.apply(koch, answers: [try Self.personFirst()])
        #expect(outcome.entries == koch)
        #expect(outcome.counts.waiting == 2 && outcome.counts.made.isEmpty)
        #expect(outcome.proposals.map(\.list) == ["order", "order"])
        let sound = try #require(outcome.proposals.first { $0.about.hasPrefix("how do most") })
        #expect(sound.today.hasSuffix("is said /kɑtʃ/") && sound.proposed.hasSuffix("/koʊk/"))
    }

    @Test
    internal func `REQ-REV-10 two reviewers who disagree change nothing`() throws {
        let koch = try SpellingReviewFixture.koch()
        let outcome = SpellingReviewFixture.apply(
            koch, answers: [try Self.personFirst()], agreeing: false)
        #expect(outcome.entries == koch)
        #expect(outcome.counts.refused == 2 && outcome.counts.waiting == 0)
        #expect(outcome.proposals.isEmpty)
    }

    @Test
    internal func `REQ-REV-5 a spelling that has changed is asked again`() throws {
        var koch = try SpellingReviewFixture.koch()
        koch.removeLast()
        let outcome = SpellingReviewFixture.apply(
            koch, answers: [try Self.personFirst()], agreeing: true)
        #expect(outcome.entries == koch)
        #expect(outcome.counts.stale == 1 && outcome.counts.covered == 0)
        #expect(outcome.orderLines.map(\.subject) == ["Koch"])
    }

    @Test
    internal func `REQ-REV-10 an answer that says what is so already proposes nothing`() throws {
        let koch = try SpellingReviewFixture.koch()
        let answer = try Self.answer(to: koch) { question in
            #""order": [\#(try SpellingReviewFixture.number(of: .name, in: question))]"#
        }
        let outcome = SpellingReviewFixture.apply(koch, answers: [answer])
        #expect(outcome.proposals.isEmpty && outcome.counts.covered == 1)
    }

    @Test
    internal func `REQ-REV-12 fixes, a meaning gone, and a meaning added`() throws {
        let koch = try SpellingReviewFixture.koch()
        let answer = try Self.answer(to: koch) { question in
            let person = try SpellingReviewFixture.number(of: .person, in: question)
            let science = try SpellingReviewFixture.number(of: .science, in: question)
            let name = try SpellingReviewFixture.number(of: .name, in: question)
            return """
                "order": [\(name)], "fix": [{"m": \(science), "gone": true}, \
                {"m": \(person), "kind": "place", "detail": "Town in Germany"}], \
                "add": [{"kind": "brand", "detail": "Oil company", "ipa": "koʊk"}]
                """
        }
        let outcome = SpellingReviewFixture.apply(koch, answers: [answer], agreeing: true)
        #expect(
            Self.lines(outcome.entries) == [
                "name | surname: kɑtʃ, koʊk", "place | Ed Koch | Town in Germany (AI): kɑtʃ",
                "brand | Oil company (AI): koʊk",
            ])
        let added = try #require(outcome.entries.last)
        #expect(added.spelling == "Koch" && added.isGeneratedOnly)
        #expect(added.pronunciations.map(\.label) == [.aiAnswer])
        #expect(added.pronunciations.map(\.reviewed) == [false])
    }

    @Test
    internal func `REQ-REV-12 a spelling's last meaning stays`() throws {
        let entry = try SpellingReviewFixture.entry(
            "amor", .name, [("ˈeɪmɔɹ", ["cmudict"]), ("ɑˈmɔɹ", ["amepd"])])
        let answer = try Self.answer(to: [entry]) { _ in #""fix": [{"m": 1, "gone": true}]"# }
        let outcome = SpellingReviewFixture.apply([entry], answers: [answer], agreeing: true)
        #expect(outcome.entries == [entry])
        #expect(outcome.counts.impossible == 1)
    }

    @Test
    internal func `REQ-ENT-2 a change that would make two entries alike is not made`() throws {
        let entries = [
            try SpellingReviewFixture.entry("Mora", .name, [("ˈmɔɹə", ["cmudict"])]),
            try SpellingReviewFixture.entry("Mora", .brand, [("ˈmɔɹə", ["generated"])]),
        ]
        let answer = try Self.answer(to: entries) { question in
            let brand = try SpellingReviewFixture.number(of: .brand, in: question)
            return #""order": [1], "fix": {"m": \#(brand), "kind": "name"}"#
        }
        let outcome = SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true)
        #expect(outcome.entries.map(\.kind).sorted() == [.name, .brand].sorted())
        #expect(outcome.counts.impossible == 1)
    }

    @Test
    internal func `REQ-REV-12 a sound of another meaning comes with its sources`() throws {
        let koch = try SpellingReviewFixture.koch()
        let answer = try Self.answer(to: koch) { question in
            let person = try SpellingReviewFixture.number(of: .person, in: question)
            let sound = try SpellingReviewFixture.letter(of: "koʊk", in: question)
            return #""order": [\#(person)], "say": {"\#(person)": "\#(sound)"}"#
        }
        let outcome = SpellingReviewFixture.apply(koch, answers: [answer], agreeing: true)
        let person = try #require(outcome.entries.first)
        #expect(person.kind == .person)
        #expect(person.pronunciations.map(\.ipa) == ["koʊk", "kɑtʃ"])
        #expect(person.pronunciations.first?.sources.map(\.rawValue) == ["wiktionary", "amepd"])
    }

    @Test
    internal func `REQ-REV-12 the override list's sound stays first`() throws {
        let entry = try SpellingReviewFixture.entry(
            "the", .word, [("ðə", ["override"]), ("ði", ["cmudict"])])
        let answer = try Self.answer(to: [entry]) { question in
            #""say": {"1": "\#(try SpellingReviewFixture.letter(of: "ði", in: question))"}"#
        }
        let outcome = SpellingReviewFixture.apply([entry], answers: [answer], agreeing: true)
        #expect(outcome.entries == [entry] && outcome.counts.made.isEmpty)
    }

    @Test
    internal func `REQ-REV-13 an agreed explainer has no mark`() throws {
        let object = [
            try SpellingReviewFixture.use(
                "object",
                [("ˈɑbdʒɛkt", ["cmudict"])],
                detail: nil,
                sense: [.noun]),
            try SpellingReviewFixture.use(
                "object",
                [("əbˈdʒɛkt", ["cmudict"])],
                detail: nil,
                sense: [.verb]),
        ]
        let answer = try Self.answer(to: object) { question in
            let noun = try #require(question.meanings.firstIndex { $0.sense == ["noun"] }) + 1
            return """
                "order": [\(noun)], "use": {"\(noun)": "a thing", "\(3 - noun)": "to disagree"}
                """
        }
        let outcome = SpellingReviewFixture.apply(object, answers: [answer], agreeing: true)
        #expect(
            Self.lines(outcome.entries) == [
                "word | a thing: ˈɑbdʒɛkt", "word | to disagree: əbˈdʒɛkt",
            ])
    }

    @Test
    internal func `REQ-REV-12 the merge applies the review last and indexes what it made`() throws {
        let records = [
            try MergeFixture.name("cmudict", "koch", ["kɑtʃ"]),
            try MergeFixture.specific("wikipedia", "Koch", .person, ["koʊk"], context: "Bill Koch"),
        ]
        let before = try MergeFixture.merge(records)
        #expect(before.spellings.orderLines.count == 1 && before.spellings.entries.isEmpty)
        let entries = before.entries.map(\.entry)
        let last = try #require(entries.last)
        let answer = try Self.answer(to: entries) { question in
            #""order": [\#(try SpellingReviewFixture.number(of: last.kind, in: question))]"#
        }
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.reviewed.answers = SpellingAnswers([answer], seen: [])
        let asked = try merger.merge(records)
        merger.reviewed.looks = LookAnswers(
            agreed: Dictionary(asked.spellings.proposals.map { ($0.identity, true) }) { $1 })
        let after = try merger.merge(records)
        #expect(after.entries.map(\.entry) == [last] + entries.dropLast())
        #expect(after.entries.map(\.sort) == Array(after.entries.indices))
    }
}
