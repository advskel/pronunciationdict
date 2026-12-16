import Testing

@testable import PronouncePipeline

/// Tests of how a Wiktionary entry's borrowing link is read (D-148).
internal struct WiktionaryLinkTests {
    @Test
    internal func `D-148 a borrowing template gives the source word and its romanization`() {
        let link = WiktionaryLink.first(in: [
            WiktionaryTemplate(name: "inh", args: ["2": "enm", "3": "pye"]),
            WiktionaryTemplate(name: "bor+", args: ["2": "ja", "3": "津波", "tr": "tsunami"]),
        ])
        #expect(link == WiktionaryLink(language: "ja", word: "津波", romanizations: ["tsunami"]))
    }

    @Test
    internal func `D-148 the etymon form names the word, and a left-out word adds a romanization`()
    {
        let link = WiktionaryLink.first(in: [
            WiktionaryTemplate(name: "etymon", args: ["2": ":bor", "3": "ja:寿司<tr:sushi>"]),
            WiktionaryTemplate(name: "bor+", args: ["2": "ja", "3": "-", "tr": "sushi"]),
            WiktionaryTemplate(name: "ety", args: ["2": ":inh", "3": "enm:x"]),
        ])
        #expect(
            link == WiktionaryLink(language: "ja", word: "寿司", romanizations: ["sushi", "sushi"]))
    }

    @Test
    internal func `D-148 a borrowing keyword counts wherever it stands in an etymon`() {
        let link = WiktionaryLink.first(in: [
            WiktionaryTemplate(
                name: "etymon",
                args: ["1": "en", "2": ":inh", "3": "enm:instant", "4": ":bor", "5": "fr:instant"]
            )
        ])
        #expect(link == WiktionaryLink(language: "fr", word: "instant", romanizations: []))
    }

    @Test
    internal func `D-148 a derivation or a cognate is not a borrowing`() {
        let link = WiktionaryLink.first(in: [
            WiktionaryTemplate(name: "der", args: ["2": "la", "3": "pīca"]),
            WiktionaryTemplate(name: "cog", args: ["1": "fr", "2": "chat"]),
        ])
        #expect(link == nil)
    }

    @Test
    internal func `D-148 a code of Wiktionary's own is looked up whole, then by its main language`()
    {
        let link = WiktionaryLink(language: "es-MX", word: "taco", romanizations: [])
        #expect(
            WiktionaryTarget.lookups(of: link).map(\.language) == ["es-MX", "es"])
    }
}
