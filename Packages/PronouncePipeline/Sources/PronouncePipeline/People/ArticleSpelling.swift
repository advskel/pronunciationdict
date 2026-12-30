import PronounceKit

/// Which well-known people are shown as the English Wikipedia spells them and not as Wikidata does,
/// whose labels have slips: *Billie Eillish*, *Christian Dopplerr* (REQ-GEN-14, D-537).
internal struct ArticleSpelling: Sendable {
    /// Nobody.
    internal static let nobody = Self(of: [], titles: [:], people: [], except: .empty)

    /// The vowel letters, whose groups are about a word's syllables.
    private static let vowels = Set("aeiouy")

    /// The article's spelling, by the name that was asked.
    private var shown: [ExactText: String] = [:]

    /// Wikidata's name, by the spelling that is shown in its place.
    internal private(set) var asked: [ExactText: String] = [:]

    /// The names whose answer gives way to the one for the article's spelling.
    internal private(set) var replaced: Set<ExactText> = []

    /// The articles' spellings to ask, since the answer was made for a slip with another number of
    /// syllables, *Isadora Duncana*; each with Wikidata's name.
    internal private(set) var toAsk: [(title: String, name: String)] = []

    /// Chooses the spellings.
    ///
    /// A name gives way to its article's title, without parentheses, when the two are written with
    /// the same letters, or each word differs in one letter at most, not the first. Its answer
    /// serves for the title when each word has as many groups of vowels; else the title has to be
    /// asked itself. The people whom a guide says whole keep Wikidata's spelling (D-523), and
    /// nobody takes a name that another person was asked by.
    ///
    /// - Parameters:
    ///   - names: The names that were asked.
    ///   - titles: The titles of the articles, by name.
    ///   - people: The names of Wikidata's people.
    ///   - table: The people in two spellings.
    internal init(
        of names: [String],
        titles: [ExactText: String],
        people: Set<ExactText>,
        except table: SamePeople
    ) {
        let kept = Set(table.rows.filter { $0.reason == .guided }.map { ExactText($0.name) })
        let answered = Set(names.map(ExactText.init))
        var taken = Set(names.map(SpellingKeys.searchKey))
        for name in names where !kept.contains(ExactText(name)) {
            guard let title = titles[ExactText(name)].map(WikidataTable.bare),
                ExactText(title) != ExactText(name), KnownPeople.isAskable(title)
            else {
                continue
            }
            let key = SpellingKeys.searchKey(title)
            if key != SpellingKeys.searchKey(name) {
                guard Self.areNear(name, title) else {
                    continue
                }
                if answered.contains(ExactText(title)), !people.contains(ExactText(title)) {
                    replaced.insert(ExactText(name))
                    asked[ExactText(title)] = name
                    continue
                }
                guard taken.insert(key).inserted else {
                    continue
                }
                guard Self.vowelGroups(of: name) == Self.vowelGroups(of: title) else {
                    toAsk.append((title, name))
                    continue
                }
            }
            shown[ExactText(name)] = title
            asked[ExactText(title)] = name
        }
    }

    /// How many groups of vowels each word of a name has.
    ///
    /// - Parameter name: The name.
    /// - Returns: The numbers.
    private static func vowelGroups(of name: String) -> [Int] {
        TakenNames.words(of: name).split(separator: " ").map { word in
            word.split { !vowels.contains($0) }.count
        }
    }

    /// Whether two names have as many words, each like the other's but for one letter.
    ///
    /// - Parameters:
    ///   - first: A name.
    ///   - second: Another.
    /// - Returns: True when they do.
    private static func areNear(_ first: String, _ second: String) -> Bool {
        let one = TakenNames.words(of: first).split(separator: " ")
        let other = TakenNames.words(of: second).split(separator: " ")
        return one.count == other.count && zip(one, other).allSatisfy(areNearWords)
    }

    /// Whether two words are the same but for one letter, added, left out, or another, and not the
    /// first.
    ///
    /// - Parameters:
    ///   - first: A word.
    ///   - second: Another.
    /// - Returns: True when they are.
    private static func areNearWords(_ first: Substring, _ second: Substring) -> Bool {
        guard first != second else {
            return true
        }
        let shared = zip(first, second).prefix { $0 == $1 }.count
        guard shared > 0, abs(first.count - second.count) <= 1 else {
            return false
        }
        let rest = (first.dropFirst(shared), second.dropFirst(shared))
        return rest.0.dropFirst(first.count >= second.count ? 1 : 0)
            == rest.1.dropFirst(second.count >= first.count ? 1 : 0)
    }

    /// The spelling that is shown for a name.
    ///
    /// - Parameter name: The name that was asked.
    /// - Returns: The article's spelling, or the name itself.
    internal func spelling(of name: String) -> String { shown[ExactText(name)] ?? name }

    /// The merge keys of the people as they are spelled.
    ///
    /// - Parameter names: The names that were asked.
    /// - Returns: The keys, without those of the names whose answer gives way.
    internal func keys(of names: [String]) -> Set<ExactText> {
        Set(
            names.filter { !replaced.contains(ExactText($0)) }
                .map { ExactText(SpellingKeys.mergeKey(spelling(of: $0))) })
    }
}
