import Foundation
import PronounceKit

/// The well-known people whose full names are asked, from Wikidata's answers (D-495, REQ-GEN-14).
internal struct KnownPeople {
    /// The answers that the list is made from, by the beginning of each file's name.
    private enum Answer: String {
        /// The English descriptions.
        case about = "about"

        /// The countries of citizenship.
        case countries = "countries"

        /// The English labels.
        case english = "names-en"

        /// The labels for all languages.
        case shared = "names-mul"

        /// The titles of the English articles.
        case titles = "titles"

        /// How many columns its rows have.
        var columns: Int {
            switch self {
            case .about, .titles:
                WikidataTable.twoColumns

            case .countries, .english, .shared:
                WikidataTable.threeColumns
            }
        }
    }

    /// One person of the answers.
    private struct Person {
        /// The item.
        let item: Substring

        /// The label, without what parentheses hold.
        let name: String

        /// The Wikipedias with an article about the person.
        let articles: Int
    }

    /// The people, the best known first, each name once.
    internal let people: [KnownPerson]

    /// The searches that find the person's English article, by the person's name: another
    /// spelling the app may have the person under.
    private let otherKeys: [ExactText: String]

    /// Reads the answers from `data/raw/`.
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Throws: `PipelineError` when a file is missing, unreadable, or not the manifest's.
    internal init(root: URL, manifest: Manifest) throws(PipelineError) {
        let table = { (answer: Answer) throws(PipelineError) in
            let file = try RawFile.read(
                PipelineConstants.wikidataKnown.rawValue,
                beginning: answer.rawValue,
                root: root,
                manifest: manifest
            )
            return try WikidataTable(file.bytes, file: file.path, columns: answer.columns)
        }
        self.init(
            names: [try table(.english), try table(.shared)],
            about: try table(.about),
            titles: try table(.titles),
            countries: try table(.countries),
            world: WorldCountries(
                text: try DirectRunner.text(PipelineConstants.westPath, root: root))
        )
    }

    /// Makes the list from the answers.
    ///
    /// - Parameters:
    ///   - names: The labels with the number of Wikipedias, English ones first.
    ///   - about: The English descriptions.
    ///   - titles: The titles of the English articles.
    ///   - countries: The countries of citizenship.
    ///   - world: The countries of the West.
    internal init(
        names: [WikidataTable],
        about: WikidataTable,
        titles: WikidataTable,
        countries: WikidataTable,
        world: WorldCountries
    ) {
        let abouts = Self.texts(about)
        let titled = Self.texts(titles)
        var lands: [Substring: [String]] = [:]
        for row in countries.rows {
            let land = WikidataTable.label(row[WikidataTable.third]).text
            if let item = WikidataTable.item(row[0]), land != WorldCountries.noCountry {
                lands[item, default: []].append(land)
            }
        }
        var keys: Set<String> = []
        var found: [KnownPerson] = []
        var others: [ExactText: String] = [:]
        for person in Self.sorted(names)
        where keys.insert(SpellingKeys.searchKey(person.name)).inserted {
            let own = lands[person.item] ?? []
            found.append(
                KnownPerson(
                    name: person.name,
                    about: abouts[person.item] ?? "",
                    countries: Array(
                        Self.once(own).prefix(PipelineConstants.directPeopleCountries)),
                    articles: person.articles,
                    area: .first(of: own.map(world.area(name:)))
                ))
            if let title = titled[person.item] {
                others[ExactText(person.name)] = SpellingKeys.searchKey(WikidataTable.bare(title))
            }
        }
        people = found
        otherKeys = others
    }

    /// The people of some answers, the best known first.
    ///
    /// - Parameter tables: The labels, in the order in which a person's is taken.
    /// - Returns: Each person once, with a name that can be asked.
    private static func sorted(_ tables: [WikidataTable]) -> [Person] {
        var seen: Set<Substring> = []
        var found: [Person] = []
        for row in tables.flatMap(\.rows) {
            guard let item = WikidataTable.item(row[0]), let articles = Int(row[1]),
                seen.insert(item).inserted
            else {
                continue
            }
            // The answers write a quotation mark of a nickname as \".
            let label = NameLetters.prepared(
                WikidataTable.label(row[WikidataTable.third]).text
                    .replacing("\\\"", with: "\""))
            let bare = WikidataTable.bare(label)
            if isAskable(bare) {
                found.append(Person(item: item, name: bare, articles: articles))
            }
        }
        return found.sorted { one, other in
            one.articles == other.articles
                ? one.name.precedesInCodePoints(other.name) : one.articles > other.articles
        }
    }

    /// The countries of a person, each once, in the order of the file (R8-21).
    ///
    /// - Parameter countries: The countries, a country perhaps more than once.
    /// - Returns: Each country at its first place.
    private static func once(_ countries: [String]) -> [String] {
        var seen: Set<String> = []
        return countries.filter { seen.insert($0).inserted }
    }

    /// The text of each item's first row.
    ///
    /// - Parameter table: Items with a label.
    /// - Returns: The texts, by item.
    private static func texts(_ table: WikidataTable) -> [Substring: String] {
        let pairs = table.rows.compactMap { row in
            WikidataTable.item(row[0]).map { ($0, WikidataTable.label(row[1]).text) }
        }
        return Dictionary(pairs) { first, _ in first }
    }

    /// Whether a label is a name that the model can be asked: in Latin letters alone, without a
    /// bar or a digit, and of at most P-GEN-13's words (R8-32).
    ///
    /// - Parameter name: The label.
    /// - Returns: True when it is.
    internal static func isAskable(_ name: String) -> Bool {
        let key = SpellingKeys.searchKey(name)
        return !key.isEmpty && !name.contains("|") && !name.contains(where: \.isNumber)
            && name.split(separator: " ").count <= PipelineConstants.directPeopleMostWords
            && key.unicodeScalars.contains { ("a"..."z").contains($0) }
            && WritingScript.hasLatin(name) && NameLetters.isLatin(name)
            && !NameLetters.isTitle(name)
    }

    /// The people that the dictionary lacks, under their own name and their article's title.
    ///
    /// - Parameter keys: The dictionary's search keys.
    /// - Returns: The people, those from outside the West first, then of unknown countries, each
    ///   part with the best known first.
    internal func missing(from keys: Set<String>) -> [KnownPerson] {
        let missing = people.filter { person in
            !keys.contains(SpellingKeys.searchKey(person.name))
                && !(otherKeys[ExactText(person.name)].map(keys.contains) ?? false)
        }
        return [WorldArea.other, .unknown, .west].flatMap { area in
            missing.filter { $0.area == area }
        }
    }
}
