import Testing

@testable import PronouncePipeline

/// Tests of the edges of which countries are a name's main ones (P-GEN-13, D-494, R8-24).
internal struct BorneNameEdgeTests {
    /// A name borne in two countries.
    ///
    /// - Parameters:
    ///   - first: The bearers in the first.
    ///   - second: The bearers in the second.
    /// - Returns: The name.
    private static func name(_ first: Int, _ second: Int) -> BorneName {
        BorneName(
            spelling: "Aki",
            count: NameTally.Count(people: first + second, countries: ["JP": first, "US": second]))
    }

    @Test(arguments: [(30, 10, ["JP", "US"]), (31, 10, ["JP"]), (29, 10, ["JP", "US"])])
    internal func `P-GEN-13 a second country is a main one up to a third of the first's bearers`(
        first: Int, second: Int, countries: [String]
    ) {
        #expect(Self.name(first, second).mainCountries == countries)
    }
}
