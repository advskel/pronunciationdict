import Foundation
import PronounceKit
import PronounceStore

/// What the last build has of a kind that keeps a well-known person off the list to ask
/// (REQ-GEN-14, D-526).
internal struct TakenNames: Sendable {
    /// Every search key.
    internal let keys: Set<String>

    /// The search keys of the persons.
    internal let personKeys: Set<String>

    /// The names and myths, each as `words(of:)` has it.
    internal let names: Set<String>

    /// Reads the last build's.
    ///
    /// - Parameter root: The repository's folder.
    /// - Throws: `PipelineError.unreadableFile` when there is no readable dictionary.
    internal init(root: URL) async throws(PipelineError) {
        let path = PipelineConstants.dictionaryPath
        do {
            let reader = try DictionaryReader(url: root.appendingPathComponent(path))
            let spellings =
                try await reader.spellings(ofKind: .name)
                + (try await reader.spellings(ofKind: .myth))
            self.init(
                keys: Set(try await reader.searchKeys().map(\.key)),
                personKeys: try await reader.keys(ofKind: .person),
                spellings: spellings)
        } catch {
            throw .unreadableFile(file: path, reason: "\(error)")
        }
    }

    /// Takes a dictionary's names.
    ///
    /// - Parameters:
    ///   - keys: Its search keys.
    ///   - personKeys: Those of its persons.
    ///   - spellings: The spellings of its names and myths.
    internal init(keys: Set<String>, personKeys: Set<String>, spellings: [String]) {
        self.keys = keys
        self.personKeys = personKeys
        names = Set(spellings.map(Self.words))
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
