import Testing

@testable import PronouncePipeline

/// Tests of the countries that a direct list names and sorts by (REQ-GEN-14, REQ-GEN-15, P-GEN-13).
internal struct WorldCountriesTests {
    /// The countries of the real list of the West.
    ///
    /// - Returns: The list.
    /// - Throws: An error when the file cannot be read.
    private static func real() throws -> WorldCountries {
        WorldCountries(
            text: try DirectRunner.text(
                PipelineConstants.westPath, root: EvaluationTests.repository))
    }

    @Test(arguments: [
        ("SU", "Soviet Union"), ("DD", "East Germany"), ("YU", "Yugoslavia"),
        ("CS", "Czechoslovakia"), ("CN", "China"), ("RU", "Russia"), ("DE", "Germany"),
        ("Kingdom of Prussia", "Kingdom of Prussia"),
    ])
    internal func `P-GEN-13 a country of the past is named by hand, not as the one that followed`(
        country: String, name: String
    ) {
        #expect(WorldCountries.name(of: country) == name)
    }

    @Test
    internal func `P-GEN-13 a country is named once in a line`() {
        #expect(WorldCountries.line(of: ["Russia", "Russia"]) == "Russia")
        #expect(
            WorldCountries.line(of: ["Germany", "East Germany", "Germany"])
                == "Germany, East Germany")
        #expect(WorldCountries.line(of: []).isEmpty)
        let codes = ["SU", "RU"].map(WorldCountries.name(of:))
        #expect(WorldCountries.line(of: codes) == "Soviet Union, Russia")
    }

    @Test(arguments: ["DD", "CS", "YU", "DE", "VA"])
    internal func `REQ-GEN-15 the list of the West has East Germany and the old states by code`(
        code: String
    ) throws {
        #expect(try Self.real().area(country: code) == .west)
    }

    @Test(arguments: [
        "Kingdom of Prussia", "Holy Roman Empire", "Weimar Republic",
        "Confederate States of America",
        "British America", "Kingdom of Romania", "Saint Kitts and Nevis", "East Germany",
    ])
    internal func `REQ-GEN-14 the old states of the West are in the West`(name: String) throws {
        #expect(try Self.real().area(name: name) == .west)
    }

    @Test(arguments: [
        "Russian Empire", "Ottoman Empire", "Soviet Union", "British Raj", "Qing dynasty",
    ])
    internal func `REQ-GEN-14 an empire of the East is outside the West`(name: String) throws {
        #expect(try Self.real().area(name: name) == .other)
    }

    @Test
    internal func `REQ-GEN-14 each line of the list of the West has a code or a hyphen and a name`()
        throws
    {
        let text = try DirectRunner.text(
            PipelineConstants.westPath, root: EvaluationTests.repository)
        let rows = text.split(separator: "\n").map { $0.split(separator: "\t").map(String.init) }
        #expect(rows.allSatisfy { $0.count == 2 && ($0[0] == "-" || $0[0].count == 2) })
        let names = rows.filter { $0[0] == "-" }.map { $0[1] }
        #expect(Set(names).count == names.count)
    }
}
