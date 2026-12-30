import Foundation
import PronounceKit
import PronounceStore

/// What the last build says, which keeps a well-known person off the list to ask (REQ-GEN-14,
/// D-526, D-534).
///
/// Only a spelling counts. A context does not: the card of *Lil Uzi Vert* says his other name,
/// *Symere Bysil*, and that of *Albert Einstein* his surname alone.
internal struct TakenNames: Sendable {
    /// The search keys of every spelling.
    internal let keys: Set<String>

    /// The search keys of the persons' spellings.
    internal let personKeys: Set<String>

    /// The names and myths, each as `words(of:)` has it.
    internal let names: Set<String>

    /// The people whom the dictionary knows by one name and says by another, by the name they are
    /// known by, each once and in order.
    internal let otherwiseNamed: [String]

    /// Reads the last build's.
    ///
    /// - Parameter root: The repository's folder.
    /// - Throws: `PipelineError.unreadableFile` when there is no readable dictionary.
    internal init(root: URL) async throws(PipelineError) {
        let path = PipelineConstants.dictionaryPath
        do {
            let reader = try DictionaryReader(url: root.appendingPathComponent(path))
            var spellings: [EntryKind: [String]] = [:]
            for kind in EntryKind.allCases {
                spellings[kind] = try await reader.spellings(ofKind: kind)
            }
            self.init(
                spellings: spellings,
                rareNames: Set(try await reader.searchKeys().filter { !$0.isListed }.map(\.key)),
                people: try await reader.contexts(ofKind: .person))
        } catch {
            throw .unreadableFile(file: path, reason: "\(error)")
        }
    }

    /// Takes a dictionary's names.
    ///
    /// - Parameters:
    ///   - spellings: The spellings of its entries, by kind.
    ///   - rareNames: The search keys of its rare names.
    ///   - people: The spelling and the context of each person.
    internal init(
        spellings: [EntryKind: [String]],
        rareNames: Set<String>,
        people: [(spelling: String, context: String)]
    ) {
        personKeys = Self.keys(of: spellings[.person] ?? [])
        keys = spellings.values.reduce(into: rareNames) { $0.formUnion(Self.keys(of: $1)) }
        names = Set(((spellings[.name] ?? []) + (spellings[.myth] ?? [])).map(Self.words))
        otherwiseNamed = Self.otherwiseNamed(people, said: keys)
    }

    /// The search keys of some spellings, the alternate ones too.
    ///
    /// - Parameter spellings: The spellings.
    /// - Returns: The keys.
    private static func keys(of spellings: [String]) -> Set<String> {
        Set(spellings.map(SpellingKeys.searchKey))
            .union(spellings.compactMap(SpellingKeys.alternateKey))
    }

    /// The people of whom an entry says a word that the name they are known by does not have.
    ///
    /// - Parameters:
    ///   - people: The spelling and the context of each person.
    ///   - said: The search keys of every spelling.
    /// - Returns: The names that nothing says, in order.
    private static func otherwiseNamed(
        _ people: [(spelling: String, context: String)], said: Set<String>
    ) -> [String] {
        var found: Set<String> = []
        for person in people where !person.context.isEmpty {
            let name = WikidataTable.bare(person.context)
            let known = Set(words(of: name).split(separator: " "))
            let own = words(of: person.spelling).split(separator: " ")
            if !own.allSatisfy(known.contains), !said.contains(SpellingKeys.searchKey(name)) {
                found.insert(name)
            }
        }
        return found.sorted { $0.precedesInCodePoints($1) }
    }

    /// The words of a spelling, without capitals and accents, by which two are the same words.
    ///
    /// - Parameter spelling: A spelling.
    /// - Returns: The words, a space between two; a hyphen parts words too.
    internal static func words(of spelling: String) -> String {
        SpellingKeys.mergeKey(spelling)
            .split(separator: " ")
            .map { SpellingKeys.searchKey(String($0)) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
