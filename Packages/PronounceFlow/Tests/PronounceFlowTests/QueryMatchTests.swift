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
        "fort lauderdale flor", "fort lauderdale fl", "fort lauderdale f", "lauderdale flor",
        "lauderdale f",
    ])
    internal func `REQ-FLOW-11 D-521 the start of a state finds a place spelled by a later word`(
        query: String
    ) throws {
        #expect(
            try way("Lauderdale", .place, "Fort Lauderdale, Florida", query) == .placeInRegion)
    }

    @Test
    internal func `REQ-FLOW-11 D-521 a place typed with every word of its context is named so`()
        throws
    {
        let name = try way(
            "Lauderdale", .place, "Fort Lauderdale, Florida", "fort lauderdale florida")
        #expect(name == .namedSo)
    }

    @Test(arguments: [
        // Another state, a word of no part of its name, and its state before its name.
        "fort lauderdale texas", "fort lauderdale flx", "fort lauderdale florida x",
        "flor lauderdale", "lauderdale texas", "fort flor",
    ])
    internal func `REQ-FLOW-11 D-521 a place is not found by a word that is none of its state's`(
        query: String
    ) throws {
        let way = try way("Lauderdale", .place, "Fort Lauderdale, Florida", query)
        #expect(way != .placeInRegion)
    }

    @Test(arguments: [EntryKind.person, .name, .word, .brand, .fiction])
    internal func `REQ-FLOW-11 D-521 only a place is found by the start of its state`(
        kind: EntryKind
    ) throws {
        let way = try way("Lauderdale", kind, "Fort Lauderdale, Florida", "fort lauderdale flor")
        #expect(way != .placeInRegion)
    }

    @Test(arguments: ["flor lauderdale", "florida lauderdale", "flor", "f lauderdale"])
    internal func `REQ-FLOW-11 D-521 a context without a head names no place`(query: String)
        throws
    {
        // Nothing comes before the parenthesis, so no part of the name is typed first.
        let way = try way("Lauderdale", .place, "(Florida Lauderdale)", query)
        #expect(way != .placeInRegion)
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
