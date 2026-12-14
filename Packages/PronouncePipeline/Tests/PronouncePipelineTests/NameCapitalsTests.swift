import Testing

@testable import PronouncePipeline

/// Tests of capitalizing names that no case-aware source spells (D-107, P-ENT-7).
internal struct NameCapitalsTests {
    @Test
    internal func `D-107 each word, and after O', D', and Mc, takes a capital`() {
        #expect(NameCapitals.capitalized("adams") == "Adams")
        #expect(NameCapitals.capitalized("o'neal") == "O'Neal")
        #expect(NameCapitals.capitalized("o’neal") == "O’Neal")
        #expect(NameCapitals.capitalized("d'amico") == "D'Amico")
        #expect(NameCapitals.capitalized("mcadams") == "McAdams")
        #expect(NameCapitals.capitalized("macdonald") == "Macdonald")
        #expect(NameCapitals.capitalized("smith-jones") == "Smith-Jones")
        #expect(NameCapitals.capitalized("jean baptiste") == "Jean Baptiste")
        #expect(NameCapitals.capitalized("mc") == "Mc")
        #expect(NameCapitals.capitalized("o") == "O")
        #expect(NameCapitals.capitalized("").isEmpty)
    }
}
