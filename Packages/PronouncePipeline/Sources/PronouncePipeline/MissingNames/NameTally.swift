/// How many people bear each name, and in which countries, with nothing about any one of them
/// (D-496).
internal struct NameTally: Sendable {
    /// What is counted of one spelling.
    internal struct Count: Equatable, Sendable {
        /// The people.
        internal var people = 0

        /// The people by country, by ISO code or, for a country of the past, by name.
        internal var countries: [String: Int] = [:]

        /// The most Wikipedias with an article about one of them.
        internal var articles = 0

        /// Whether the source has the name itself, borne or not.
        internal var isListed = false

        /// Adds the count of another source or file.
        ///
        /// - Parameter other: The other count.
        internal mutating func add(_ other: Self) {
            people += other.people
            articles = max(articles, other.articles)
            isListed = isListed || other.isListed
            for (country, count) in other.countries {
                countries[country, default: 0] += count
            }
        }
    }

    /// The columns of a row that every table has: the spelling, its people, and its countries.
    private static let fewestColumns = 3

    /// The columns with the articles and whether the name is listed.
    private static let mostColumns = 5

    /// The counts, by spelling.
    internal private(set) var counts: [String: Count] = [:]

    /// The rows, by spelling in code-point order: the spelling, its people, each country with its
    /// people, the most first, as `IN:12,US:3`, and, when there is either, the most Wikipedias
    /// about one of them and whether the name is listed.
    internal var rows: [String] {
        counts.keys.sorted { $0.precedesInCodePoints($1) }.map { spelling in
            let count = counts[spelling] ?? Count()
            let countries = count.countries.sorted { one, other in
                one.value == other.value
                    ? one.key.precedesInCodePoints(other.key) : one.value > other.value
            }
            .map { "\($0.key):\($0.value)" }
            let row = "\(spelling)\t\(count.people)\t\(countries.joined(separator: ","))"
            return count.articles == 0 && !count.isListed
                ? row : row + "\t\(count.articles)\t\(count.isListed ? 1 : 0)"
        }
    }

    /// Reads a country with its people, such as `IN:12`.
    ///
    /// - Parameter cell: The text.
    /// - Returns: Both, or nil without a number.
    private static func country(_ cell: Substring) -> (String, Int)? {
        guard let colon = cell.lastIndex(of: ":"), let people = Int(cell[colon...].dropFirst())
        else {
            return nil
        }
        return (String(cell[..<colon]), people)
    }

    /// Counts the names of a person.
    ///
    /// - Parameters:
    ///   - name: The full name.
    ///   - countries: The countries, each once.
    ///   - articles: The Wikipedias with an article about the person.
    internal mutating func add(person name: String, countries: Set<String>, articles: Int) {
        let one = Count(
            people: 1,
            countries: Dictionary(uniqueKeysWithValues: countries.map { ($0, 1) }),
            articles: articles
        )
        for word in PersonName.words(of: name) {
            counts[word.spelling, default: Count()].add(one)
        }
    }

    /// Notes that the source has a name itself.
    ///
    /// - Parameter spelling: The name.
    internal mutating func list(_ spelling: String) {
        counts[spelling, default: Count()].isListed = true
    }

    /// Adds a row of a table.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - file: The file it is from, for the error.
    /// - Throws: `PipelineError.unreadableFile` for a broken row.
    internal mutating func add(row: Substring, file: String) throws(PipelineError) {
        let cells = row.split(separator: "\t", omittingEmptySubsequences: false)
        guard [Self.fewestColumns, Self.mostColumns].contains(cells.count),
            let people = Int(cells[1])
        else {
            throw .unreadableFile(file: file, reason: "a broken row: \(row)")
        }
        let countries = cells[Self.fewestColumns - 1].split(separator: ",").compactMap { cell in
            Self.country(cell)
        }
        var count = Count(
            people: people, countries: Dictionary(countries) { first, _ in first })
        if cells.count == Self.mostColumns {
            count.articles = Int(cells[Self.fewestColumns]) ?? 0
            count.isListed = cells.last == "1"
        }
        counts[String(cells[0]), default: Count()].add(count)
    }
}
