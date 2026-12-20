import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the queries the time budgets are measured with (P-DEV-3, P-DEV-4, REQ-UI-32).
internal struct TimingQueriesTests {
    /// Keys of a test, each popular enough to be timed.
    ///
    /// - Parameters:
    ///   - keys: The keys.
    ///   - popularity: Their popularity.
    /// - Returns: The rows, in key order.
    private static func rows(_ keys: [String], popularity: Int = 150) -> [SearchKeyRow] {
        keys.sorted().map { SearchKeyRow(key: $0, popularity: popularity, display: $0) }
    }

    @Test
    internal func `D-276 the long names are no keys and are typed letter by letter`() {
        let rows = Self.rows(["cunningham", "montgomery", "richardson", "washington", "williamson"])
        // Every third long key, each joined with the next one taken.
        #expect(TimingQueries.missingNames(rows) == ["cunnington"])
        #expect(
            TimingQueries.keystrokes(of: "cunniton") == [
                "c", "cu", "cun", "cunn", "cunni", "cunnit", "cunnito", "cunniton",
            ])
        // A made-up name that is a key, a short key, and a rare key give no name.
        let taken = rows + Self.rows(["cunnington"], popularity: 1)
        #expect(TimingQueries.missingNames(taken.sorted { $0.key < $1.key }).isEmpty)
        #expect(TimingQueries.missingNames(Self.rows(["cunning", "washing"])).isEmpty)
        let rare = Self.rows(["cunningham", "montgomery", "washington"], popularity: 99)
        #expect(TimingQueries.missingNames(rare).isEmpty)
    }

    @Test
    internal func `REQ-UI-32 the searches come in P-DEV-3's four groups`() {
        let rows =
            Self.rows(["cunningham", "montgomery", "richardson", "washington", "williamson"])
            + [SearchKeyRow(key: "peabodyma", popularity: 150, display: "Peabody MA")]
        let groups = TimingQueries.groups(rows)
        #expect(groups.map(\.name) == ["prefix", "typo", "two words", TimingQueries.missingGroup])
        // Every seventh popular key: the first, cunningham, gives prefixes of 2 to 8 letters
        // and four typos.
        #expect(
            groups[0].queries == ["cu", "cun", "cunn", "cunni", "cunnin", "cunning", "cunningh"])
        #expect(groups[1].queries == ["cunnigham", "cunninngham", "cunnnigham", "qunningham"])
        #expect(groups[2].queries == ["Peabody M"])
        #expect(groups[3].queries.count == "cunnington".count)
    }

    @Test
    internal func `REQ-UI-32 the lookups are the popular keys the searches start from`() {
        let keys = (0..<15).map { "key\(String(repeating: "a", count: $0 + 1))" }
        let rows = Self.rows(keys) + Self.rows(["rare"], popularity: 1)
        #expect(TimingQueries.lookups(rows) == [keys[0], keys[7], keys[14]])
    }
}
