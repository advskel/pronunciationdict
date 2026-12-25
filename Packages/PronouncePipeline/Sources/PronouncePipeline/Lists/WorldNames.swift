import Foundation
import PronounceKit

/// The names from around the world that `gaps` offers as the list `world-names` (REQ-GEN-1, D-470):
/// those that people bear on Wikidata, words of the names of its people, and those that only
/// Wiktionary has, the names of well-known people first.
internal struct WorldNames {
    /// The answers of Wikidata about people, each named as its file begins.
    private enum Answer: String {
        /// How many people of each country Wikidata has, and how many with a family name.
        case countries = "countries"

        /// The people in several Wikipedias, with how many.
        case known = "known"

        /// The people without a family name of their own on Wikidata.
        case noFamilyName = "no-family-name"

        /// The people without a given name of their own on Wikidata.
        case noGivenName = "no-given-name"

        /// The titles of English Wikipedia's articles about the well-known people.
        case titles = "titles"

        /// How many cells each of its rows has.
        var columns: Int {
            self == .titles ? WikidataTable.twoColumns : WikidataTable.threeColumns
        }
    }

    /// What is known of the words of some people's names.
    private struct Words {
        /// How many people have each word, by its spelling, for each search key.
        private(set) var spellings: [String: [ExactText: Int]] = [:]

        /// How many people of each country have a word of each search key.
        private(set) var countries: [String: [Substring: Int]] = [:]

        /// Counts a word of a person's name.
        ///
        /// - Parameters:
        ///   - word: The word.
        ///   - people: The person's countries.
        mutating func add(_ word: (key: String, spelling: String), of people: Set<Substring>) {
            spellings[word.key, default: [:]][ExactText(word.spelling), default: 0] += 1
            for country in people {
                countries[word.key, default: [:]][country, default: 0] += 1
            }
        }

        /// How many people have a word.
        ///
        /// - Parameter key: Its search key.
        /// - Returns: The people.
        func people(_ key: String) -> Int { spellings[key]?.values.reduce(0, +) ?? 0 }

        /// The country most of the people with a word are from.
        ///
        /// - Parameter key: Its search key.
        /// - Returns: The country's item, or nil when no person's is known.
        func country(_ key: String) -> Substring? {
            countries[key]?.min { ($1.value, $0.key) < ($0.value, $1.key) }?.key
        }
    }

    /// The spellings of the names, collected one kind after another.
    private struct Spellings {
        /// How many people bear each spelling, for each search key.
        private(set) var all: [String: [ExactText: Int]] = [:]

        /// Adds a name that no earlier kind has.
        ///
        /// - Parameters:
        ///   - key: Its search key.
        ///   - words: How many people bear each spelling.
        mutating func add(_ key: String, _ words: [ExactText: Int]) {
            if all[key] == nil {
                all[key] = words
            }
        }

        /// Counts people who bear a spelling.
        ///
        /// - Parameters:
        ///   - name: The spelling.
        ///   - people: The people.
        mutating func count(_ name: String, people: Int) {
            all[SpellingKeys.searchKey(name), default: [:]][ExactText(name), default: 0] += people
        }
    }

    /// The names, those to ask first in front, one for each search key.
    internal let lines: [GapLine]

    /// The search keys of the names that people bear on Wikidata: only these are asked about when
    /// the dictionary has the spelling as something else (*Dieter*, *He*).
    internal let borne: Set<String>

    /// Reads the lists.
    ///
    /// - Parameters:
    ///   - root: The repository's folder.
    ///   - manifest: The manifest.
    /// - Throws: `PipelineError` when an answer of Wikidata's or the names that `import wiktionary`
    ///   writes are missing or unreadable.
    internal init(root: URL, manifest: Manifest) throws(PipelineError) {
        let people = { (answer: Answer) throws(PipelineError) in
            let file = try RawFile.read(
                PipelineConstants.wikidataPeople.rawValue,
                beginning: answer.rawValue,
                root: root,
                manifest: manifest
            )
            return try WikidataTable(file.bytes, file: file.path, columns: answer.columns)
        }
        guard
            let data = FileManager.default.contents(
                atPath: root.appendingPathComponent(PipelineConstants.namesPath).path),
            let wiktionary = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(PipelineConstants.namesPath)
        }
        self.init(
            borne: try WikidataImporter.bearers(root: root, manifest: manifest),
            familyLess: try people(.noFamilyName),
            givenLess: try people(.noGivenName),
            countries: try people(.countries),
            titles: try people(.titles),
            known: try people(.known),
            wiktionary: wiktionary.split(separator: "\n").map(String.init)
        )
    }

    /// Makes the list.
    ///
    /// - Parameters:
    ///   - items: The names that people bear, by item.
    ///   - familyLess: Those without a family name: an item, a country, and a name in each row.
    ///   - givenLess: Those without a given name, in the same way.
    ///   - countries: The countries: an item, its people, and those of them with a family name.
    ///   - titles: The well-known people: an item and an article's title.
    ///   - known: How many Wikipedias have an article about a person: an item, the number, a name.
    ///   - wiktionary: The names Wiktionary has.
    internal init(
        borne items: [Substring: [WikidataImporter.Bearers]],
        familyLess: WikidataTable,
        givenLess: WikidataTable,
        countries: WikidataTable,
        titles: WikidataTable,
        known: WikidataTable,
        wiktionary: [String]
    ) {
        var spellings = Spellings()
        for bearers in items.values.joined() where Self.isName(bearers.name) {
            spellings.count(bearers.name, people: bearers.count)
        }
        borne = Set(spellings.all.keys)
        // D-470: a country whose people Wikidata seldom gives a family name.
        let covered = Self.covered(countries)
        let family = Self.words(of: familyLess)
        for (key, words) in family.spellings
        where family.people(key) >= PipelineConstants.fewestPeopleWithWord
            && !(family.country(key).map(covered.contains) ?? false)
        {
            spellings.add(key, words)
        }
        let famous = Self.famous(titles: titles, known: known)
        for (key, words) in famous.spellings {
            spellings.add(key, words)
        }
        let given = Self.words(of: givenLess)
        for (key, words) in given.spellings
        where given.people(key) >= PipelineConstants.fewestPeopleWithWord {
            spellings.add(key, words)
        }
        for name in wiktionary where Self.isName(name) {
            spellings.add(SpellingKeys.searchKey(name), [ExactText(name): 0])
        }
        let names = spellings.all.compactMap { key, words in
            WikidataImporter.mostBorne(words).map { name in
                (
                    key: key, name: name, fame: famous.fame[key] ?? 0,
                    people: words.values.reduce(0, +)
                )
            }
        }
        lines = names.sorted { first, second in
            (second.fame, second.people, first.key) < (first.fame, first.people, second.key)
        }
        .map { GapLine(spelling: $0.name) }
    }

    /// The countries whose people Wikidata mostly gives a family name (D-470).
    ///
    /// - Parameter countries: The countries: an item, its people, and those with a family name.
    /// - Returns: Their items.
    private static func covered(_ countries: WikidataTable) -> Set<Substring> {
        Set(
            countries.rows.compactMap { row in
                guard let country = WikidataTable.item(row[0]), let all = Double(row[1]),
                    let named = Double(row[WikidataTable.third]),
                    named >= all * PipelineConstants.familyNamesKnown
                else {
                    return nil
                }
                return country
            })
    }

    /// The words of the names of well-known people.
    ///
    /// - Parameters:
    ///   - titles: An item and an article's title in each row.
    ///   - known: An item, how many Wikipedias have an article, and a name in each row.
    /// - Returns: How many people have each word, and the most Wikipedias that have an article
    ///   about one of them, by search key.
    private static func famous(titles: WikidataTable, known: WikidataTable) -> (
        spellings: [String: [ExactText: Int]], fame: [String: Int]
    ) {
        var articles: [Substring: Int] = [:]
        for row in known.rows {
            if let person = WikidataTable.item(row[0]), let count = Int(row[1]) {
                articles[person] = max(articles[person] ?? 0, count)
            }
        }
        var fame: [String: Int] = [:]
        var titled: [String: [ExactText: Int]] = [:]
        for row in titles.rows {
            guard let person = WikidataTable.item(row[0]) else {
                continue
            }
            for word in Self.words(in: WikidataTable.label(row[1]).text) {
                titled[word.key, default: [:]][ExactText(word.spelling), default: 0] += 1
                fame[word.key] = max(fame[word.key] ?? 0, articles[person] ?? 0)
            }
        }
        return (titled, fame)
    }

    /// Whether a text can be asked about as a name: letters, and the marks that names have, with a
    /// capital at the start; no initial, no capitals alone, and at most three words.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for *Strapáč*, false for *J.* or *DJ*.
    internal static func isName(_ text: String) -> Bool {
        let words = text.split(separator: " ")
        let key = SpellingKeys.searchKey(text)
        return (1...PipelineConstants.nameMostWords).contains(words.count)
            && key.count > 1 && text.first?.isLetter == true
            && key.unicodeScalars.allSatisfy(isNameLetter)
            && !text.contains(".")
            && !SpellingForm.isCapitalsOnly(text)
    }

    /// Whether a search key's letter can be in a name.
    ///
    /// - Parameter letter: The letter.
    /// - Returns: True for a Latin letter, a space, and a hyphen.
    private static func isNameLetter(_ letter: Unicode.Scalar) -> Bool {
        ("a"..."z").contains(letter) || letter == " " || letter == "-"
    }

    /// The words of a person's name that can be names, each once.
    ///
    /// - Parameter label: The name, such as "Droupadi Murmu".
    /// - Returns: Each word with its search key.
    private static func words(in label: String) -> [(key: String, spelling: String)] {
        let name = WikidataTable.bare(label).prefix { $0 != "," }
        var seen: Set<String> = []
        return name.split(separator: " ").compactMap { word in
            guard word.count >= PipelineConstants.nameWordFewestLetters,
                word.first?.isUppercase == true, word.last?.isLetter == true
            else {
                return nil
            }
            let spelling = String(word)
            let key = SpellingKeys.searchKey(spelling)
            guard key.count >= PipelineConstants.nameWordFewestLetters, isName(spelling),
                seen.insert(key).inserted
            else {
                return nil
            }
            return (key, spelling)
        }
    }

    /// The words of people's names, counted.
    ///
    /// - Parameter table: A person, a country, and a name in each row, a row for each country.
    /// - Returns: The words.
    private static func words(of table: WikidataTable) -> Words {
        var people: [Substring: (name: Substring, countries: Set<Substring>)] = [:]
        for row in table.rows {
            guard let person = WikidataTable.item(row[0]) else {
                continue
            }
            var known = people[person] ?? (row[WikidataTable.third], [])
            if let country = WikidataTable.item(row[1]) {
                known.countries.insert(country)
            }
            people[person] = known
        }
        var words = Words()
        for person in people.values {
            for word in Self.words(in: WikidataTable.label(person.name).text) {
                words.add(word, of: person.countries)
            }
        }
        return words
    }
}
