import Testing

@testable import PronouncePipeline

/// Tests of the people who are spelled as their articles are (REQ-GEN-14, D-537).
internal struct ArticleSpellingTests {
    /// The spellings of some people.
    ///
    /// - Parameters:
    ///   - titles: The articles' titles, by name.
    ///   - others: Further names that were asked.
    ///   - people: Further names of Wikidata's.
    /// - Returns: The spellings.
    /// - Throws: `PipelineError.invalidRecord` for a broken table.
    private static func spellings(
        _ titles: [String: String], others: [String], people: [String]
    ) throws -> ArticleSpelling {
        ArticleSpelling(
            of: titles.keys.sorted() + others,
            titles: Dictionary(
                uniqueKeysWithValues: titles.map { (ExactText($0.key), $0.value) }),
            people: Set((titles.keys + people).map(ExactText.init)),
            except: try SamePeople.read(
                "name\tapp\treason\nSergey Lavrov\tSergei Lavrov\tguide\n"
                    + "Erick Fromm\tErich Fromm\ttitle\n",
                file: "same")
        )
    }

    @Test
    internal func `D-537 a person is spelled as the article is, where a letter differs`() throws {
        let same = [
            "Billie Eillish": "Billie Eilish", "Christian Dopplerr": "Christian Doppler",
            "Karl Weierstraß": "Karl Weierstrass", "B.F. Skinner": "B. F. Skinner",
            "John Smyth": "John Smith (poet)", "Erick Fromm": "Erich Fromm",
        ]
        let others = [
            // Another first letter, two letters, other words, one taken, and one a guide says.
            "Kathy Moe": "Cathy Moe", "Alejo Carpanter": "Alejo Carpentier",
            "William Butler Yeats": "W. B. Yeats", "Jon Roe": "John Roe",
            "Sergey Lavrov": "Sergei Lavrov",
        ]
        let spellings = try Self.spellings(
            same.merging(others) { first, _ in first }, others: ["John Roe"], people: ["John Roe"])
        for (name, title) in same {
            #expect(spellings.spelling(of: name) == WikidataTable.bare(title))
            #expect(spellings.asked[ExactText(WikidataTable.bare(title))] == name)
        }
        for name in others.keys {
            #expect(spellings.spelling(of: name) == name)
        }
        #expect(spellings.replaced.isEmpty && spellings.toAsk.isEmpty)
    }

    @Test
    internal func `D-537 a slip that adds a syllable is asked again, and then gives way`() throws {
        let titles = ["Isadora Duncana": "Isadora Duncan"]
        let before = try Self.spellings(titles, others: [], people: [])
        #expect(before.toAsk.map(\.title) == ["Isadora Duncan"])
        #expect(before.spelling(of: "Isadora Duncana") == "Isadora Duncana")
        let after = try Self.spellings(titles, others: ["Isadora Duncan"], people: [])
        #expect(after.toAsk.isEmpty)
        #expect(after.replaced == [ExactText("Isadora Duncana")])
        #expect(after.asked[ExactText("Isadora Duncan")] == "Isadora Duncana")
        // Another person of the title's name keeps both.
        let namesake = try Self.spellings(
            titles, others: ["Isadora Duncan"], people: ["Isadora Duncan"])
        #expect(namesake.replaced.isEmpty)
    }
}
