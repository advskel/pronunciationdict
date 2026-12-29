import PronounceKit
import PronounceStore

/// The names that people bear and the dictionary lacks, in the order to ask them (D-494, D-496).
internal struct MissingNames {
    /// Why a name is not asked.
    internal enum Omission: Hashable, Sendable {
        /// The spelling is no name's.
        case fault(NameFault)

        /// M33's table says it without the AI (D-488).
        case pinyin

        /// One person has it, and it is one letter from a common word.
        case slip

        /// What the report calls it.
        internal var name: String {
            switch self {
            case .fault(let fault):
                fault.rawValue

            case .pinyin:
                "in the table of pinyin"

            case .slip:
                "one slip from a common word"
            }
        }
    }

    /// How well known a name is; the better known are asked first.
    private enum Fame: Int, CaseIterable {
        /// Someone with a Wikipedia article has it.
        case known = 0

        /// Two or more people have it.
        case shared = 1

        /// One person has it, or a list only.
        case single = 2
    }

    /// The country of names in pinyin.
    private static let pinyinCountry = "CN"

    /// The names, by search key.
    internal let names: [String: BorneName]

    /// What a slip makes of the dictionary's common words.
    private let slips: Set<String>

    /// Joins the sources.
    ///
    /// - Parameters:
    ///   - tables: The counts of each source, in any order.
    ///   - japanese: JMnedict's names, in small letters.
    ///   - rows: The search keys of the last build, which are not missing.
    internal init(tables: [NameTally], japanese: some Sequence<String>, rows: [SearchKeyRow]) {
        let keys = Set(rows.map(\.key))
        var found: [String: BorneName] = [:]
        for (written, count) in tables.lazy.flatMap(\.counts) {
            // Composed, and without a Greek or Cyrillic letter that looks Latin (R8-32).
            let spelling = NameLetters.prepared(written)
            let key = SpellingKeys.searchKey(spelling)
            if !keys.contains(key) {
                if found[key] == nil {
                    found[key] = BorneName(spelling: spelling, count: count)
                } else {
                    found[key]?.add(count, spelled: spelling)
                }
            }
        }
        for letters in japanese where !keys.contains(letters) {
            let count = NameTally.Count(countries: ["JP": 1], isListed: true)
            let spelling = letters.prefix(1).uppercased() + letters.dropFirst()
            if found[letters] == nil {
                found[letters] = BorneName(spelling: spelling, count: count)
            }
        }
        names = found
        let common = rows.filter { row in
            row.isListed && row.popularity >= PipelineConstants.commonWordPopularity
                && row.key.count >= PipelineConstants.commonWordLetters
        }
        slips = common.reduce(into: Set<String>()) { slips, row in
            slips.formUnion(LetterSlips.of(row.key))
        }
    }

    /// How well known a name is.
    ///
    /// - Parameter name: The name.
    /// - Returns: Its group.
    private static func fame(_ name: BorneName) -> Fame {
        if name.count.articles > 0 {
            return .known
        }
        return name.count.people > 1 ? .shared : .single
    }

    /// Why a name is not asked.
    ///
    /// - Parameters:
    ///   - key: Its search key.
    ///   - name: The name.
    /// - Returns: The reason, or nil when it is asked.
    private func omission(of key: String, _ name: BorneName) -> Omission? {
        // Wikipedia's people have odd names too, such as *LeRoi*, so only broken text is left out.
        if let fault = NameFault.fault(of: name.spelling, key: key),
            name.count.articles == 0 || fault == .brokenText
        {
            return .fault(fault)
        }
        if name.mainCountries.first == Self.pinyinCountry,
            PinyinReading.guess(of: name.spelling) != nil
        {
            return .pinyin
        }
        let isSingle = name.count.people == 1 && name.count.articles == 0 && !name.count.isListed
        return isSingle && slips.contains(key) ? .slip : nil
    }

    /// The names to ask and what is left out.
    ///
    /// Those borne mostly in the West and Latin America come after all others, and in both halves
    /// the names of Wikipedia's people come first, then those of two or more people.
    ///
    /// - Parameter world: The countries of the West.
    /// - Returns: The names in order, and the number left out for each reason.
    internal func toAsk(world: WorldCountries) -> (names: [BorneName], left: [Omission: Int]) {
        var left: [Omission: Int] = [:]
        // The rest of the world first, then the West, each with its three groups.
        var groups = (Fame.allCases + Fame.allCases).map { _ in [BorneName]() }
        for (key, name) in names {
            if let omission = omission(of: key, name) {
                left[omission, default: 0] += 1
                continue
            }
            let isWestern = name.mainCountries.first.map(world.area(country:)) == .west
            let half = isWestern ? Fame.allCases.count : 0
            groups[half + Self.fame(name).rawValue].append(name)
        }
        let sorted = groups.flatMap { group in
            group.sorted { one, other in
                let (first, second) = (one.count, other.count)
                if first.articles != second.articles {
                    return first.articles > second.articles
                }
                return first.people == second.people
                    ? one.spelling.precedesInCodePoints(other.spelling)
                    : first.people > second.people
            }
        }
        return (sorted, left)
    }
}
