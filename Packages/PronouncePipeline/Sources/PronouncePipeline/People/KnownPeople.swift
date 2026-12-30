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

        /// The name that is asked, without what parentheses hold.
        let name: String

        /// The whole label, with a title that the name leaves out (D-526).
        let label: String

        /// The Wikipedias with an article about the person.
        let articles: Int
    }

    /// The people, the best known first, each name once.
    internal let people: [KnownPerson]

    /// The searches that find the person's whole label and English article, by the person's
    /// name: other spellings the app may have the person under.
    private let otherKeys: [ExactText: [String]]

    /// The title of each person's English article, whole, by the person's name (REQ-MRG-16).
    internal let titles: [ExactText: String]

    /// How well known they are, by the search keys of their names, labels, and articles' titles
    /// (D-525).
    internal var fame: Fame {
        var articles: [String: Int] = [:]
        for person in people {
            let keys =
                [SpellingKeys.searchKey(person.name)] + (otherKeys[ExactText(person.name)] ?? [])
            for key in keys where !key.isEmpty {
                articles[key] = max(articles[key] ?? 0, person.articles)
            }
        }
        return Fame(articles: articles)
    }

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
        var others: [ExactText: [String]] = [:]
        var articles: [ExactText: String] = [:]
        for person in Self.sorted(names, titles: titled)
        where keys.insert(SpellingKeys.searchKey(person.name)).inserted {
            let own = lands[person.item] ?? []
            found.append(
                KnownPerson(
                    name: person.name,
                    label: person.label,
                    about: abouts[person.item] ?? "",
                    countries: Array(
                        Self.once(own).prefix(PipelineConstants.directPeopleCountries)),
                    articles: person.articles,
                    area: .first(of: own.map(world.area(name:)))
                ))
            articles[ExactText(person.name)] = titled[person.item]
            others[ExactText(person.name)] =
                ([person.label] + (titled[person.item].map { [WikidataTable.bare($0)] } ?? []))
                .map(SpellingKeys.searchKey)
        }
        people = found
        otherKeys = others
        self.titles = articles
    }

    /// The people of some answers, the best known first.
    ///
    /// - Parameters:
    ///   - tables: The labels, in the order in which a person's is taken.
    ///   - titles: The titles of the English articles, by item.
    /// - Returns: Each person once, with a name that can be asked.
    private static func sorted(_ tables: [WikidataTable], titles: [Substring: String])
        -> [Person]
    {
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
            if let name = askedName(bare, title: titles[item].map(WikidataTable.bare)),
                isAskable(name)
            {
                found.append(Person(item: item, name: name, label: bare, articles: articles))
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

    /// The name to ask for a label: the label itself, but for one with a digit (D-526).
    ///
    /// A title after a comma is left out when only it has the digit, as in *Arthur Wellesley, 1st
    /// Duke of Wellington*. Another digit is part of the name when the person's English article
    /// is titled so, as *50 Cent* is; else the label holds a date or a number, and is not asked.
    ///
    /// - Parameters:
    ///   - label: The label, without what parentheses hold.
    ///   - title: The title of the English article, without the same.
    /// - Returns: The name, or nil when the label is none.
    internal static func askedName(_ label: String, title: String?) -> String? {
        guard label.contains(where: \.isNumber) else {
            return label
        }
        let name = String(label.prefix { $0 != "," })
        if name != label, !name.contains(where: \.isNumber) {
            return name.trimmingSpaces
        }
        return label == title ? label : nil
    }

    /// Whether a label is a name that the model can be asked: in Latin letters alone, without a
    /// bar, and of at most P-GEN-13's words (R8-32).
    ///
    /// - Parameter name: The label.
    /// - Returns: True when it is.
    internal static func isAskable(_ name: String) -> Bool {
        let key = SpellingKeys.searchKey(name)
        return !key.isEmpty && !name.contains("|")
            && name.split(separator: " ").count <= PipelineConstants.directPeopleMostWords
            && key.unicodeScalars.contains { ("a"..."z").contains($0) }
            && WritingScript.hasLatin(name) && NameLetters.isLatin(name)
            && !NameLetters.isTitle(name)
    }

    /// The people that the dictionary lacks (D-526).
    ///
    /// Someone is left out when the dictionary says a person of the name's, the label's, or the
    /// article title's letters, or a name or a myth of the very words; not for another entry of
    /// these letters, as the asteroid *Annefrank* is. A name of one word is left out for any. Only
    /// a spelling counts, not a context (D-534).
    ///
    /// - Parameter dictionary: What the last build has.
    /// - Returns: The people, those from outside the West first, then of unknown countries, each
    ///   part with the best known first.
    internal func missing(from dictionary: TakenNames) -> [KnownPerson] {
        let missing = people.filter { person in
            let keys =
                [SpellingKeys.searchKey(person.name)] + (otherKeys[ExactText(person.name)] ?? [])
            let words = TakenNames.words(of: person.name)
            return words.contains(" ")
                ? !keys.contains(where: dictionary.personKeys.contains)
                    && !dictionary.names.contains(words)
                : !keys.contains(where: dictionary.keys.contains)
        }
        return [WorldArea.other, .unknown, .west].flatMap { area in
            missing.filter { $0.area == area }
        }
    }

    /// The names of the people whom the dictionary says by another name, and who are too little
    /// known for the list, or are listed under another label (D-534).
    ///
    /// - Parameter dictionary: What the last build has.
    /// - Returns: The names that can be asked, but for those of the list's people.
    internal func otherwiseNamed(in dictionary: TakenNames) -> [String] {
        let listed = Set(
            people.flatMap { person in
                [SpellingKeys.searchKey(person.name)]
                    + (otherKeys[ExactText(person.name)] ?? [])
            })
        return dictionary.otherwiseNamed.filter { name in
            Self.isAskable(name) && !name.contains(where: \.isNumber)
                && !listed.contains(SpellingKeys.searchKey(name))
        }
    }
}
