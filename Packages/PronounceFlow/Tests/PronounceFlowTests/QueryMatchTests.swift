import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of how an entry answers a query of several words (REQ-FLOW-11, D-489).
@Suite
internal struct QueryMatchTests {
    /// How an entry answers a query.
    ///
    /// - Parameters:
    ///   - spelling: The entry's spelling.
    ///   - kind: Its kind.
    ///   - context: Its context.
    ///   - query: The query.
    /// - Returns: The way.
    /// - Throws: `EntryError` for a broken rule.
    private func way(_ spelling: String, _ kind: EntryKind, _ context: String, _ query: String)
        throws -> QueryMatch
    {
        QueryMatch.of(
            try TestEntries.said(spelling, kind, ["ˈpibədi"], context),
            to: SpellingKeys.tokens(query))
    }

    @Test(arguments: [
        ("Peabody", EntryKind.place, "Peabody, Massachusetts", "peabody massachusetts"),
        ("Peabody", .place, "Peabody, Massachusetts", "massachusetts peabody"),
        ("Jolie", .person, "Angelina Jolie", "Angelina Jolie"),
        ("Bolívar", .person, "Simón Bolívar (general)", "simon bolivar"),
        ("Schröder", .person, "Gerhard Schröder", "gerhard schroeder"),
        ("Sayers", .person, "Dorothy L. Sayers", "Dorothy Sayers"),
        ("Rush Limbaugh", .person, "Rush Hudson Limbaugh III", "rush limbaugh"),
    ])
    internal func `REQ-FLOW-11 an entry of just the typed words is named so`(
        spelling: String, kind: EntryKind, context: String, query: String
    ) throws {
        #expect(try way(spelling, kind, context, query) == .namedSo)
    }

    @Test(arguments: ["peabody ma", "peabody mass", "peabody m"])
    internal func `D-91 a town is found by the start of its region`(query: String) throws {
        #expect(
            try way("Peabody", .place, "Peabody, Massachusetts", query) == .placeInRegion)
    }

    @Test(arguments: [
        ("Delano Roosevelt", "Franklin D. Roosevelt", "franklin roosevelt", QueryMatch.everyWord),
        ("Delano Roosevelt", "Franklin Delano Roosevelt", "franklin roosevelt", .everyWord),
        ("van Gogh", "Vincent van Gogh", "vincent gogh", .everyWord),
        ("Caonillas", "Río Caonillas", "cao cao", .other),
        ("Cao", "Chi Cao", "cao cao", .other),
        ("Getty", "John Paul Getty", "john paul", .other),
        ("Bolívar", "Simón Bolívar", "bolivar simon buckner", .other),
    ])
    internal func `REQ-FLOW-11 an entry with other words is not named so`(
        spelling: String, context: String, query: String, expected: QueryMatch
    ) throws {
        #expect(try way(spelling, .person, context, query) == expected)
    }
}
