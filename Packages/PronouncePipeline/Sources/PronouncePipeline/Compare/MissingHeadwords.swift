import Foundation
import PronounceKit
import PronounceStore

/// Lists the headwords the dictionary lacks: those of Wiktionary that the word frequency list or a
/// private reference has and the last build does not answer (REQ-GEN-1, REQ-EVAL-7, D-446).
internal struct MissingHeadwords {
    /// The headwords, in REQ-GEN-1's order.
    internal let lines: [MissingHeadword]

    /// The headwords left out only because the lookup corrects them to another word.
    internal let corrected: [MissingHeadword]

    /// How many headwords of Wiktionary each rule left out, and how many each group has.
    internal let counts: HeadwordCounts

    /// The spellings that may be missing: those whose key no entry and no accepted answer has.
    ///
    /// - Parameters:
    ///   - words: The word frequency list, most frequent first.
    ///   - references: Each reference's rows.
    ///   - known: The keys the last build or an accepted chunk has.
    /// - Returns: The spellings by key.
    internal static func candidates(
        words: [String], references: [ReferencePlace: [ReferenceRow]], known: Set<String>
    ) -> [String: HeadwordCandidate] {
        var candidates: [String: HeadwordCandidate] = [:]
        for (index, word) in words.enumerated() {
            let key = SpellingKeys.searchKey(word)
            guard !key.isEmpty, !known.contains(key) else {
                continue
            }
            var candidate = candidates[key] ?? HeadwordCandidate()
            candidate.rank = candidate.rank ?? index + 1
            candidate.spellings.append(word)
            candidates[key] = candidate
        }
        for place in ReferencePlace.allCases {
            for row in references[place] ?? [] where !known.contains(row.key) {
                candidates[row.key, default: HeadwordCandidate()].spellings.append(row.spelling)
                candidates[row.key]?.references.insert(place)
            }
        }
        return candidates
    }

    /// Lists what is missing.
    ///
    /// - Parameters:
    ///   - candidates: The spellings that may be missing, by key.
    ///   - headwords: Wiktionary's headwords with those keys.
    ///   - snapshot: The last build, as `gaps` reads it.
    ///   - rows: The last build's search keys, in order.
    /// - Returns: The list.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal static func list(
        candidates: [String: HeadwordCandidate],
        headwords: [String: [WiktionaryHeadword]],
        snapshot: DictionarySnapshot,
        rows: [SearchKeyRow]
    ) async throws(PipelineError) -> Self {
        let found = headwords.compactMap { key, entries in candidates[key]?.line(from: entries) }
            .sorted { $0.precedes($1) }
        let counted = rows.filter { snapshot.keys.contains($0.key) }
        let fates = try await ParallelWork.map(
            found, together: PipelineConstants.headwordsTogether
        ) { some in
            let screen = try CorrectionScreen(keys: counted)
            var decided: [HeadwordFate] = []
            for line in some {
                decided.append(try await fate(of: line, snapshot: snapshot, screen: screen))
            }
            return decided
        }
        let with = { (fate: HeadwordFate) in zip(found, fates).filter { $0.1 == fate }.map(\.0) }
        return Self(
            lines: with(.asked),
            corrected: with(.corrected),
            counts: HeadwordCounts(lines: found, fates: fates)
        )
    }

    /// What becomes of a headword without an entry.
    ///
    /// - Parameters:
    ///   - line: The headword.
    ///   - snapshot: The last build.
    ///   - screen: What tells most words the lookup does not correct.
    /// - Returns: Whether it is asked, or why not.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    private static func fate(
        of line: MissingHeadword,
        snapshot: DictionarySnapshot,
        screen: CorrectionScreen
    ) async throws(PipelineError) -> HeadwordFate {
        let spelling = line.spelling
        if line.group == .frequency,
            !GapFilter.hasVowelLetter(spelling) || spelling.contains(where: \.isNumber)
        {
            return .notRead
        }
        // As `gaps` reads D-386: a phrase of known words is built from them by the lookup.
        let words = spelling.split { $0 == " " || $0 == "-" }
            .map { SpellingKeys.searchKey(String($0)) }
            .filter { !$0.isEmpty }
        if words.count > 1, words.allSatisfy(snapshot.keys.contains) {
            return .knownWords
        }
        if try await snapshot.inflectionAnswers(spelling) {
            return .builtForm
        }
        guard screen.mayCorrect(spelling) else {
            return .asked
        }
        return try await snapshot.lookupAnswers(spelling) ? .corrected : .asked
    }
}
