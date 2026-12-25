import Foundation
import PronounceFlow
import PronounceKit

/// Finds the language of a native spelling of Wikidata's (D-475).
///
/// It is the one the spelling is tagged with or the item names; else the one its script belongs to;
/// and for a script of several languages the one that most of the bearers' countries speak.
internal struct WikidataLanguage {
    /// The tags that name no language.
    private static let noLanguage: Set<Substring> = ["", "mis", "mul", "und", "zxx"]

    /// The languages of the app's that Wikidata tags otherwise.
    private static let otherCodes: [Substring: String] = [
        "bs": "sh", "cmn": "zh", "hr": "sh", "hyw": "hy", "sr": "sh",
    ]

    /// The scripts of one language, or of one that nearly all of its names are in.
    private static let ownScripts = [
        "Armn": "hy", "Beng": "bn", "Ethi": "am", "Geor": "ka", "Grek": "el", "Gujr": "gu",
        "Guru": "pa", "Hang": "ko", "Hebr": "he", "Hira": "ja", "Kana": "ja", "Khmr": "km",
        "Knda": "kn", "Laoo": "lo", "Mlym": "ml", "Mymr": "my", "Orya": "or", "Sinh": "si",
        "Taml": "ta", "Telu": "te", "Thai": "th", "Tibt": "bo",
    ]

    /// The countries whose names a script of several languages writes, with their language.
    private static let countries: [String: [Substring: String]] = [
        "Arab": [
            "Q79": "ar", "Q262": "ar", "Q398": "ar", "Q794": "fa", "Q796": "ar", "Q805": "ar",
            "Q810": "ar", "Q817": "ar", "Q822": "ar", "Q842": "ar", "Q843": "ur", "Q846": "ar",
            "Q851": "ar", "Q858": "ar", "Q878": "ar", "Q889": "fa", "Q948": "ar", "Q1016": "ar",
            "Q1028": "ar", "Q1049": "ar", "Q219060": "ar",
        ],
        "Cyrl": [
            "Q159": "ru", "Q184": "be", "Q212": "uk", "Q219": "bg", "Q221": "mk", "Q225": "sh",
            "Q232": "kk", "Q236": "sh", "Q403": "sh", "Q711": "mn", "Q813": "ky", "Q863": "tg",
            "Q15180": "ru", "Q34266": "ru", "Q36704": "sh", "Q83286": "sh", "Q133356": "uk",
            "Q139319": "ru", "Q243610": "uk", "Q2305208": "ru",
        ],
        "Deva": ["Q668": "hi", "Q837": "ne"],
        "Hani": [
            "Q17": "ja", "Q148": "zh", "Q423": "ko", "Q865": "zh", "Q884": "ko", "Q8646": "zh",
            "Q8733": "zh", "Q9903": "zh", "Q13426199": "zh",
        ],
    ]

    /// The codes of the languages the system names, by their English names.
    private static let codes: [String: String] = {
        var found: [String: String] = [:]
        for code in Locale.LanguageCode.isoLanguageCodes.map(\.identifier).sorted() {
            guard let tag = LanguageTag(code), let name = LanguageNames.knownName(of: tag) else {
                continue
            }
            // Of a language with a code of two letters and one of three, the short one.
            if found[name].map({ $0.count > code.count }) ?? true {
                found[name] = code
            }
        }
        return found
    }()

    /// The languages each item names as its name's, by their English names.
    private let named: [Substring: [String]]

    /// How many bearers of each item come from each country.
    private let bearers: [Substring: [(country: Substring, count: Int)]]

    /// Takes in what Wikidata says of the items.
    ///
    /// - Parameters:
    ///   - named: The languages the items name: an item and an English name in each row.
    ///   - countries: The bearers' countries: an item, a country, and a count in each row.
    internal init(named: WikidataTable, countries: WikidataTable) {
        var names: [Substring: [String]] = [:]
        for row in named.rows {
            if let item = WikidataTable.item(row[0]) {
                names[item, default: []].append(WikidataTable.label(row[1]).text)
            }
        }
        self.named = names
        var people: [Substring: [(country: Substring, count: Int)]] = [:]
        for row in countries.rows {
            if let item = WikidataTable.item(row[0]), let country = WikidataTable.item(row[1]) {
                people[item, default: []].append(
                    (country, Int(row[WikidataTable.third]) ?? 0))
            }
        }
        bearers = people
    }

    /// The app's language of a code of Wikidata's, without script and region.
    ///
    /// - Parameter tag: The code, such as `zh-hant` or `sr-cyrl`.
    /// - Returns: The language, or nil when it names none.
    private static func language(_ tag: some StringProtocol) -> LanguageTag? {
        let main = Substring(tag).prefix { $0 != "-" }
        return noLanguage.contains(main) ? nil : LanguageTag(otherCodes[main] ?? String(main))
    }

    /// The language of a spelling.
    ///
    /// - Parameters:
    ///   - label: The spelling with its tag, in a script other than Latin.
    ///   - item: The name's item.
    /// - Returns: The language, or nil when nothing says which it is.
    internal func language(of label: WikidataTable.Label, item: Substring) -> LanguageTag? {
        if let tagged = Self.language(label.tag) {
            return tagged
        }
        let candidates = Set((named[item] ?? []).compactMap { Self.codes[$0] })
            .compactMap(Self.language)
            .filter { WritingScript.isWritten(label.text, in: WritingScript.scripts(of: $0)) }
        if candidates.count == 1 {
            return candidates.first
        }
        if let script = Self.ownScripts.keys.sorted().first(where: { script in
            WritingScript.isWritten(label.text, in: [script])
        }) {
            return Self.ownScripts[script].flatMap(LanguageTag.init)
        }
        return spoken(by: item, writing: label.text)
    }

    /// The language that most of an item's bearers' countries speak, of those that a spelling's
    /// script writes.
    ///
    /// - Parameters:
    ///   - item: The item.
    ///   - text: The spelling.
    /// - Returns: The language, or nil when no bearer's country says.
    private func spoken(by item: Substring, writing text: String) -> LanguageTag? {
        guard
            let script = Self.countries.keys.sorted().first(where: { script in
                WritingScript.isWritten(text, in: [script])
            })
        else {
            return nil
        }
        var counts: [String: Int] = [:]
        for bearer in bearers[item] ?? [] {
            if let code = Self.countries[script]?[bearer.country] {
                counts[code, default: 0] += bearer.count
            }
        }
        return counts.min { ($1.value, $0.key) < ($0.value, $1.key) }
            .flatMap { LanguageTag($0.key) }
    }
}
