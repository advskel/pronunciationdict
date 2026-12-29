import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the further ways to type a place: with the state that only its description names
/// (REQ-IDX-1, D-518), and with *Ft.* for *Fort* (D-521).
internal struct EntryKeyAliasTests {
    /// A place with a description and no context.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - detail: The description.
    ///   - kind: The kind.
    ///   - context: The context.
    /// - Returns: The entry.
    /// - Throws: `EntryError`.
    private static func place(
        _ spelling: String, _ detail: String?, kind: EntryKind = .place, context: String = ""
    ) throws -> Entry {
        try SpellingReviewFixture.entry(
            spelling, kind, [("ˈbɔstən", ["wikipedia"])], context: context, detail: detail)
    }

    @Test(arguments: [
        ("Boston", "Capital and largest city in Massachusetts, United States", "MA"),
        ("Chicago", "Most populous city in Illinois, US", "IL"),
        ("Gary", "City in Indiana", "IN"),
        ("Brooklyn", "Borough of New York City", "NY"),
        ("Charleston", "Capital of West Virginia", "WV"),
        ("Fircrest", "City in Washington state", "WA"),
        ("Atlanta", "Capital and most populous city of Georgia, U.S.", "GA"),
        ("Alpharetta", "City in Georgia", "GA"),
    ])
    internal func `REQ-IDX-1 a city is found with the state its description names (D-518)`(
        spelling: String, detail: String, code: String
    ) throws {
        let state = try #require(
            PipelineConstants.postalAbbreviations.first { $0.value == code }?.key)
        let towns = [ExactText("Alpharetta, Georgia"): 1]
        // Without a context, and with that of an article titled "Boston".
        for context in ["", spelling] {
            let place = try Self.place(spelling, detail, context: context)
            let keys = EntryKey.stateKeys(of: place, towns: towns)
            #expect(
                keys.map(\.key) == [spelling + state, spelling + code].map(SpellingKeys.searchKey))
            #expect(keys.allSatisfy { $0.isAlias && !$0.isFromSpelling })
            #expect(Set(keys.map(\.text)) == ["\(spelling), \(state)"])
        }
    }

    @Test(arguments: [
        // Two states, none, one inside another name, and the state itself.
        ("Kansas City", "City in Missouri and Kansas"), ("Paris", "Capital of France"),
        ("Ensenada", "City in Baja California, Mexico"),
        ("Capitol", "Seat of the US Congress in Washington, D.C."),
        ("Cali", "California, informally"),
        // The country of Georgia, whose towns the Census list lacks.
        ("Tbilisi", "Capital and largest city of Georgia"),
        ("Batumi", "City in Georgia, formerly in the USSR"),
    ])
    internal func `REQ-IDX-1 a place in no single state gets no key of one (D-518)`(
        spelling: String, detail: String
    ) throws {
        #expect(EntryKey.stateKeys(of: try Self.place(spelling, detail), towns: [:]).isEmpty)
    }

    @Test
    internal func `REQ-IDX-1 a place with a context, and what is no place, keep their keys`() throws
    {
        let detail = "City in Indiana"
        let told = try Self.place("Gary", detail, context: "Gary, Indiana")
        let brand = try Self.place("Gary", detail, kind: .brand)
        let bare = try Self.place("Gary", nil)
        for entry in [told, brand, bare] {
            #expect(EntryKey.stateKeys(of: entry, towns: [:]).isEmpty)
        }
    }

    @Test(arguments: ["CA", "LA", "Mass.", "D.C."])
    internal func `REQ-IDX-1 an abbreviation gets no state behind it (D-518)`(
        spelling: String
    ) throws {
        // "caca" would find California, and "laca" Los Angeles.
        let place = try Self.place(spelling, "City or state in California")
        #expect(EntryKey.stateKeys(of: place, towns: [:]).isEmpty)
        let full = try Self.place("St. Helena", "City in California")
        #expect(EntryKey.stateKeys(of: full, towns: [:]).count == 2)
    }

    @Test
    internal func `REQ-IDX-1 a place named Fort is found as Ft too (D-521)`() throws {
        let worth = try Self.place("Fort Worth", nil, context: "Fort Worth, Texas")
        let keys = EntryKey.fortKeys(of: worth)
        #expect(keys.map(\.key) == ["ftworth", "ftworthtexas", "ftworthtx"])
        #expect(keys.map(\.text) == ["Fort Worth", "Fort Worth, Texas", "Fort Worth, Texas"])
        #expect(keys.map(\.isAlias) == [true, true, true])
        // The word at the start alone, and only of a place.
        #expect(EntryKey.fortKeys(of: try Self.place("Fortaleza", nil)).isEmpty)
        #expect(EntryKey.fortKeys(of: try Self.place("Old Fort Niagara", nil)).isEmpty)
        #expect(EntryKey.fortKeys(of: try Self.place("Fort Minor", nil, kind: .brand)).isEmpty)
    }

    @Test
    internal func `REQ-IDX-5 a further way to type a place stays out of the key list`() throws {
        let entries = [
            try Self.place("Boston", "Largest city in Massachusetts, United States"),
            try Self.place("Worth", nil, context: "Fort Worth, Texas"),
        ]
        let result = Merger(names: MergeFixture.names, wordRanks: [:])
            .index(
                SamePeopleStep.Outcome(entries: entries, further: [:]),
                origin: KeyOrigin(rare: [], sourced: []),
                leading: [:]
            )
        let rows = Dictionary(uniqueKeysWithValues: result.searchKeys.map { ($0.key, $0) })
        for (key, display) in [
            ("bostonmassachusetts", "Boston, Massachusetts"),
            ("bostonma", "Boston, Massachusetts"), ("ftworthtx", "Fort Worth, Texas"),
        ] {
            let row = try #require(rows[key])
            #expect(row.display == display)
            #expect(!row.isListed)
        }
        #expect(rows["boston"]?.isListed == true)
        #expect(rows["fortworthtx"]?.isListed == true)
        let boston = try #require(result.entries.first { $0.entry.spelling == "Boston" })
        #expect(boston.keys == ["boston", "bostonmassachusetts", "bostonma"])
    }
}
