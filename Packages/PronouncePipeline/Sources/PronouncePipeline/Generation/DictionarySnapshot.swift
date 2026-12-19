import Foundation
import PronounceKit
import PronounceStore

/// What `gaps` reads from the last build: which search keys have an entry, the lookup's steps
/// 3 and 4 over them, and the canaries of each kind (REQ-GEN-1, REQ-GEN-2, D-317, D-319, D-324).
internal struct DictionarySnapshot {
    /// The search keys that have an entry, an entry only `generated` gives counting as none
    /// (D-324).
    internal let keys: Set<String>

    /// The canaries that can be picked, for each kind (D-319).
    internal let canaries: [EntryKind: [Canary]]

    /// The dictionary.
    private let reader: DictionaryReader

    /// The lookup's matcher over every key, for step 4 (D-317).
    private let matcher: KeyMatcher

    /// Whether an entry counts as none for `gaps`: every pronunciation comes only from
    /// `generated` (D-324).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when only the AI answers give it.
    internal static func isOnlyGenerated(_ entry: Entry) -> Bool {
        entry.pronunciations.allSatisfy { $0.sources == [PipelineConstants.generated] }
    }

    /// The canary an entry makes, if any: one with an `en-US` pronunciation that two or more
    /// source families give, the AI answers not counted (REQ-GEN-2, D-319).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The canary, or nil.
    internal static func canary(of entry: Entry) -> Canary? {
        let accepted = entry.pronunciations.filter { pronunciation in
            let families = Set(
                pronunciation.sources.filter { $0 != PipelineConstants.generated }.map { source in
                    PipelineConstants.sourceProfiles[source]?.family ?? source.rawValue
                })
            return pronunciation.language.isAmericanEnglish
                && families.count >= PipelineConstants.canaryFamilies
        }
        guard !accepted.isEmpty else {
            return nil
        }
        return Canary(
            line: GapLine(spelling: entry.spelling, context: entry.context),
            accepted: accepted.map(\.ipa))
    }

    /// Reads the last build.
    ///
    /// - Parameters:
    ///   - url: The dictionary.
    ///   - answered: The search keys accepted chunks answer, the only ones an entry from
    ///     `generated` alone can have.
    ///   - exampleKeys: The keys of the instructions' examples, never canaries (D-319).
    /// - Returns: The snapshot.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal static func read(url: URL, answered: Set<String>, exampleKeys: Set<String>)
        async throws(PipelineError) -> Self
    {
        do {
            let opened = try DictionaryReader(url: url)
            let rows = try await opened.searchKeys()
            var keyList = SearchKeyList()
            for row in rows {
                try keyList.append(key: row.key, popularity: row.popularity, display: row.display)
            }
            var shownKeys = Set(rows.map(\.key))
            for key in answered.intersection(shownKeys) {
                let entries = try await opened.entries(forKey: key)
                if entries.allSatisfy(isOnlyGenerated) {
                    shownKeys.remove(key)
                }
            }
            var pools: [EntryKind: [Canary]] = [:]
            let shared = try await opened.entries(
                withPronunciationSources: PipelineConstants.canaryFamilies)
            for entry in shared
            where !exampleKeys.contains(SpellingKeys.searchKey(entry.spelling)) {
                if let canary = canary(of: entry) {
                    pools[entry.kind, default: []].append(canary)
                }
            }
            return Self(
                keys: shownKeys, canaries: pools, reader: opened, matcher: KeyMatcher(list: keyList)
            )
        } catch let error as PipelineError {
            throw error
        } catch {
            throw .unreadableFile(file: url.path, reason: "\(error)")
        }
    }

    /// Whether the lookup answers a word on its own, so that an AI entry would hide its answer
    /// (D-317): step 3 builds it from an entry, or step 4 corrects it automatically.
    ///
    /// - Parameter word: The word.
    /// - Returns: True when the lookup answers it.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal func lookupAnswers(_ word: String) async throws(PipelineError) -> Bool {
        var bases: [(base: InflectionBase, entries: [Entry])] = []
        do {
            for base in InflectionBase.candidates(of: word) {
                let entries = try await reader.entries(forKey: SpellingKeys.searchKey(base.text))
                bases.append((base, entries.filter { !Self.isOnlyGenerated($0) }))
            }
        } catch {
            throw .unreadableFile(file: PipelineConstants.dictionaryPath, reason: "\(error)")
        }
        // Step 3, as the lookup runs it: every `word` base before any `name` base (D-244).
        for kind in [EntryKind.word, .name] {
            for (base, entries) in bases {
                if let entry = entries.first(where: { $0.kind == kind }),
                    WordForms.inflection(spelling: word, base: entry, ending: base.ending) != nil
                {
                    return true
                }
            }
        }
        // Step 4 (P-SRCH-5, D-245, D-307).
        let matches = matcher.correctionMatches(
            of: word, count: PipelineConstants.didYouMeanCount + 1)
        return matcher.automaticCorrection(in: matches) != nil
    }
}
