import Foundation

/// What a line of OpenAlex's author files gives: the name, and the countries of the institutions
/// (D-496).
///
/// Everything else in the line, the author's identity included, is never read.
internal struct OpenAlexAuthor: Equatable, Sendable {
    /// What stands before the name; the line's first such field is the author's own.
    private static let nameStart = Data(#""display_name":""#.utf8)

    /// What stands before the list of the institutions.
    private static let placesStart = Data(#""affiliations":"#.utf8)

    /// What stands after it.
    private static let placesEnd = Data(#""last_known_institutions":"#.utf8)

    /// What stands before a country's code.
    private static let countryStart = Data(#""country_code":""#.utf8)

    /// The letters of a country's code.
    private static let codeLetters = 2

    /// The quotation mark that ends a text.
    private static let quote = UInt8(ascii: "\"")

    /// What makes the next letter of a text mean itself.
    private static let escape = UInt8(ascii: "\\")

    /// The name.
    internal let name: String

    /// The ISO codes of the countries, each once.
    internal let countries: Set<String>

    /// Reads a line.
    ///
    /// The files hold about a terabyte and a half of JSON, so the two fields are found by their
    /// bytes, and only the name is decoded.
    ///
    /// - Parameter line: The line.
    internal init?(line: Data) {
        guard let start = line.range(of: Self.nameStart)?.upperBound else {
            return nil
        }
        var end = start
        while end < line.endIndex, line[end] != Self.quote {
            end += line[end] == Self.escape ? Self.codeLetters : 1
        }
        guard end < line.endIndex,
            let text = try? JSONDecoder().decode(String.self, from: line[(start - 1)...end])
        else {
            return nil
        }
        name = text
        var codes: Set<String> = []
        if let places = line.range(of: Self.placesStart, in: end..<line.endIndex)?.upperBound {
            let last =
                line.range(of: Self.placesEnd, in: places..<line.endIndex)?.lowerBound
                ?? line.endIndex
            var from = places
            while let code = line.range(of: Self.countryStart, in: from..<last)?.upperBound,
                code + Self.codeLetters <= last
            {
                from = code + Self.codeLetters
                codes.insert(String(bytes: line[code..<from], encoding: .ascii) ?? "")
            }
        }
        countries = codes
    }
}
