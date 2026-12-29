import PronounceKit
import Testing

/// Tests of the edges of which entries share a card (REQ-UI-9, D-498, R8-24).
internal struct CardShareEdgeTests {
    @Test
    internal func `REQ-UI-9 a word with a capital is no small word that keeps a name off its card`()
        throws
    {
        let entries = try [
            TestEntries.said("Yankee", .word, ["ˈjæŋki"]),
            TestEntries.said("Yankee", .name, ["ˈjɑŋki", "ˈjæŋki"]),
        ]
        #expect(TestEntries.cards(entries, typed: "Yankee").count == 1)
        // In small letters it is a small word, and the name keeps its own card.
        let small = try [
            TestEntries.said("yankee", .word, ["ˈjæŋki"]),
            TestEntries.said("Yankee", .name, ["ˈjɑŋki", "ˈjæŋki"]),
        ]
        #expect(TestEntries.cards(small, typed: "yankee").count == 2)
    }
}
