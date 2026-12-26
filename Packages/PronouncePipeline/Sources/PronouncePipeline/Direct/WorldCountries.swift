import Foundation

/// The countries of the West and of Latin America (`data/direct/west.tsv`, D-494).
///
/// Every other country is outside them. A line holds a country's ISO code, or a hyphen for a
/// former one, and the English name by which Wikidata calls it.
internal struct WorldCountries: Sendable {
    /// What Wikidata gives as the country of someone without one.
    internal static let noCountry = "statelessness"

    /// The codes of the West.
    private let codes: Set<String>

    /// The names of the West.
    private let names: Set<String>

    /// Reads the list.
    ///
    /// - Parameter text: The file's text.
    internal init(text: String) {
        let rows = text.split(whereSeparator: \.isNewline)
            .map { $0.split(separator: "\t").map(String.init) }
            .filter { $0.count > 1 }
        codes = Set(rows.map { $0[0] }).subtracting(["-"])
        names = Set(rows.map { $0[1] })
    }

    /// The name of a country as the tables of names have it, for a question.
    ///
    /// - Parameter country: Its ISO code, or its name when it has none.
    /// - Returns: The name in English.
    internal static func name(of country: String) -> String {
        // Foundation calls China "China mainland".
        country == "CN"
            ? "China"
            : Locale(identifier: "en_US_POSIX").localizedString(forRegionCode: country) ?? country
    }

    /// The part of the world of a country.
    ///
    /// - Parameter name: Its English name on Wikidata.
    /// - Returns: The part.
    internal func area(name: String) -> WorldArea { names.contains(name) ? .west : .other }

    /// The part of the world of a country as the tables of names have it (D-494).
    ///
    /// - Parameter country: Its ISO code, or its name when it has none.
    /// - Returns: The part.
    internal func area(country: String) -> WorldArea {
        codes.contains(country) || names.contains(country) ? .west : .other
    }
}
