import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the second round of evidence, about the descriptions the first left open (REQ-REV-8,
/// D-449).
internal struct CloserEvidenceTests {
    /// What Wikipedia answered with these pages, without definitions.
    ///
    /// - Parameter pages: The pages.
    /// - Returns: The second round's view of it.
    /// - Throws: An error if the answer cannot be read.
    private static func closer(_ pages: [[String: Any]]) throws -> CloserEvidence {
        var wikipedia = WikipediaEvidence()
        try wikipedia.read(Data(EvidenceFixture.answer(pages).utf8))
        return CloserEvidence(
            evidence: DescriptionEvidence(
                wikipedia: wikipedia, wiktionary: WiktionaryDefinitions(of: [])))
    }

    /// An entry the AI described.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: What the check needs of it.
    /// - Throws: An error if it has no description.
    private static func described(_ entry: Entry) throws -> DescribedEntry {
        try #require(DescribedEntry(entry, popularity: 1))
    }

    @Test
    internal func `REQ-REV-8 the article that the best line of a page of meanings names is given`()
        throws
    {
        let entry = try Self.described(
            EvidenceFixture.entry("Fairmont", .brand, "Luxury hotel chain"))
        let page = EvidenceFixture.meanings(
            "Fairmont",
            "* [[Fairmont, Indiana]], a town\n* [[Fairmont Hotels#Now|Fairmont Hotels]], hotels")
        let first = try Self.closer([page])
        #expect(first.namedTitles(for: [entry]) == ["Fairmont Hotels"])
        // Until it is asked for, the line itself is given.
        #expect(
            first.pieces(for: entry).map(\.text) == [
                "Wikipedia, Fairmont may be: Fairmont Hotels, hotels"
            ])
        let article = EvidenceFixture.page(
            "Fairmont Hotels",
            "'''Fairmont Hotels''' is a chain of luxury hotels.\n\n== History ==\n"
                + "It began in 1907.\n\nThe chain grew to seventy luxury hotels.")
        let second = try Self.closer([page, article])
        #expect(second.namedTitles(for: [entry]).isEmpty)
        #expect(
            second.pieces(for: entry) == [
                EvidencePiece(
                    text: "Wikipedia, Fairmont Hotels: Fairmont Hotels is a chain of luxury "
                        + "hotels.",
                    link: "https://en.wikipedia.org/wiki/Fairmont_Hotels"),
                EvidencePiece(
                    text: "Wikipedia, Fairmont Hotels, further on: The chain grew to seventy "
                        + "luxury hotels.",
                    link: "https://en.wikipedia.org/wiki/Fairmont_Hotels"),
            ])
    }

    @Test
    internal func `REQ-REV-8 a series gives only the passages that name the entry`() throws {
        let entry = try Self.described(
            EvidenceFixture.entry("Tirion", .fiction, "City of the Elves", context: "Middle-earth"))
        let closer = try Self.closer([
            EvidenceFixture.page(
                "Middle-earth",
                "'''Middle-earth''' is a setting.\n\nRivendell is a city.\n\n* [[Tirion]], a city"),
            EvidenceFixture.missing("Tirion"),
        ])
        #expect(
            closer.wholeTitles(for: [entry]) == ["Middle-earth", "List of Middle-earth characters"])
        #expect(
            closer.pieces(for: entry).map(\.text) == [
                "Wikipedia, Middle-earth, further on: Tirion, a city"
            ])
    }

    @Test
    internal func `REQ-REV-8 the page of meanings beside an article is asked for`() throws {
        let entry = try Self.described(
            EvidenceFixture.entry("Jotunheim", .place, "Mountains in Norway"))
        let article = EvidenceFixture.page("Jotunheim", "'''Jotunheim''' is a land of giants.")
        let closer = try Self.closer([article])
        #expect(closer.meaningsTitles(for: [entry]) == ["Jotunheim (disambiguation)"])
        #expect(closer.wholeTitles(for: [entry]) == ["Jotunheim"])
        let beside = EvidenceFixture.meanings(
            "Jotunheim (disambiguation)", "* [[Jotunheimen]], mountains in Norway")
        // The line links to the page it was read on, not to the article beside it (REQ-REV-9).
        #expect(
            try Self.closer([article, beside]).pieces(for: entry) == [
                EvidencePiece(
                    text: "Wikipedia, Jotunheim may be: Jotunheimen, mountains in Norway",
                    link: "https://en.wikipedia.org/wiki/Jotunheim_(disambiguation)"),
                EvidencePiece(
                    text: "Wikipedia, Jotunheim: Jotunheim is a land of giants.",
                    link: "https://en.wikipedia.org/wiki/Jotunheim"),
            ])
    }

    @Test
    internal func `REQ-REV-8 a long passage begins at the sentence that says it`() {
        let long = String(repeating: "Nothing is here. ", count: 30)
        #expect(
            EvidencePiece.window(of: long + "The city is old. More.", on: ["city"])
                == "The city is old. More.")
        #expect(EvidencePiece.window(of: "A city.", on: ["city"]) == "A city.")
    }
}
