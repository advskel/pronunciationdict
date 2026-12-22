import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the lines of known kind that are hidden in the category chunks (REQ-CAT-6).
internal struct CategoryControlsTests {
    /// The hidden lines of some entries.
    ///
    /// - Parameters:
    ///   - drafts: The entries.
    ///   - ordinaryWords: Wiktionary's small-letter headwords.
    ///   - popular: The most popular search keys.
    /// - Returns: Each line's spelling and the kind expected.
    private static func lines(
        _ drafts: [EntryDraft], ordinaryWords: Set<ExactText>, popular: Set<String>
    ) -> [String] {
        CategoryControls(ordinaryWords: ordinaryWords, popular: popular)
            .lines(from: CategoryOutcome(drafts: drafts))
            .map { "\($0.question.spelling): \($0.expected ?? "")" }
    }

    /// An article of Wikipedia whose infobox decides its kind.
    ///
    /// - Parameters:
    ///   - spelling: Its spelling.
    ///   - kind: The kind.
    /// - Returns: Its entry.
    /// - Throws: An error when it breaks a rule.
    private static func article(_ spelling: String, _ kind: EntryKind) throws -> EntryDraft {
        let record = try MergeFixture.article(
            spelling, kind, context: "\(spelling) (article)", detail: "Something")
        return try MergeFixture.draft([record])
    }

    @Test
    internal func `REQ-CAT-6 a hidden word is popular and in three families`() throws {
        let beta = try MergeFixture.draft(
            ["wiktionary", "misaki_gold", "moby"].map { source in
                try MergeFixture.word(source, "beta", ["ˈbeɪtə"])
            })
        let rare = try MergeFixture.draft([MergeFixture.word("wiktionary", "gamma", ["ˈɡæmə"])])
        #expect(
            Self.lines([beta, rare], ordinaryWords: [], popular: ["beta", "gamma"])
                == ["beta: word"])
        #expect(Self.lines([beta, rare], ordinaryWords: [], popular: []).isEmpty)
    }

    @Test
    internal func `REQ-CAT-6 no hidden article is on an everyday animal or drug`() throws {
        let drafts = try [
            Self.article("Beetle", .science), Self.article("Betula", .science),
            Self.article("Aspirin", .medicine), Self.article("Mona", .title),
        ]
        let ordinary = Set(["beetle", "aspirin", "mona"].map { ExactText($0) })
        #expect(
            Self.lines(drafts, ordinaryWords: ordinary, popular: [])
                == ["Betula: science", "Mona: title"])
    }
}
