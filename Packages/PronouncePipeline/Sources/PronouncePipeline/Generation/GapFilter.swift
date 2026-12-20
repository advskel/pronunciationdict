import PronounceKit

/// Decides which lines of a list `gaps` lists (REQ-GEN-1, REQ-GEN-6, D-316, D-317, D-323,
/// D-324, D-345).
internal struct GapFilter {
    /// The last build.
    private let snapshot: DictionarySnapshot

    /// The search keys accepted chunks answer, in any list (D-323).
    private let acceptedKeys: Set<String>

    /// The matches accepted chunks answer (D-318).
    private let acceptedMatches: Set<GapMatch>

    /// The matches already in a chunk, waiting or written in this run.
    private var taken: Set<GapMatch>

    /// The search keys already in a chunk, waiting or written in this run.
    private var takenKeys: Set<String>

    /// Makes a filter.
    ///
    /// - Parameters:
    ///   - snapshot: The last build.
    ///   - accepted: The accepted chunks.
    ///   - pending: The lines of the chunks waiting for answers.
    internal init(snapshot: DictionarySnapshot, accepted: AcceptedChunks, pending: [GapLine]) {
        self.snapshot = snapshot
        acceptedKeys = accepted.answeredKeys
        acceptedMatches = accepted.answeredMatches
        taken = Set(pending.map(\.match))
        takenKeys = Set(pending.map(\.match.key))
    }

    /// Whether a spelling is made only of letters that fold to a to z (D-317).
    ///
    /// - Parameter word: The spelling.
    /// - Returns: True for *naive* or *café*, false for *don't*, *x-ray*, or *mp3*.
    internal static func isPlainLetters(_ word: String) -> Bool {
        !word.isEmpty
            && word.allSatisfy { character in
                let folded = SpellingKeys.searchKey(String(character))
                return character.isLetter && folded.count == 1
                    && folded.unicodeScalars.allSatisfy { ("a"..."z").contains($0) }
            }
    }

    /// Whether a spelling has a vowel letter, a, e, i, o, u, or y after folding (D-345).
    ///
    /// - Parameter word: The spelling.
    /// - Returns: True for *rhythm* or *Émile*, false for *shh*, *pfft*, or *hmm*.
    internal static func hasVowelLetter(_ word: String) -> Bool {
        SpellingKeys.searchKey(word).unicodeScalars.contains { scalar in
            "aeiouy".unicodeScalars.contains(scalar)
        }
    }

    /// Whether a line is listed, and if so marks it taken.
    ///
    /// A spelling with an entry in the last build is not (D-316, D-324). A place is not when an
    /// accepted chunk answers its spelling and context; a name or a word is not when an
    /// accepted chunk of any list answers its spelling (REQ-GEN-6, D-323). A word is not when
    /// it has anything but letters that fold to a to z or no vowel letter, or the lookup answers
    /// it (D-317, D-345).
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - list: Its list.
    /// - Returns: True when it is listed.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal mutating func takes(_ line: GapLine, list: GapList) async throws(PipelineError)
        -> Bool
    {
        let match = line.match
        guard !match.key.isEmpty, !snapshot.keys.contains(match.key), !taken.contains(match)
        else {
            return false
        }
        if list == .places {
            guard !acceptedMatches.contains(match) else {
                return false
            }
        } else {
            guard !acceptedKeys.contains(match.key), !takenKeys.contains(match.key) else {
                return false
            }
            if list == .words {
                guard Self.isPlainLetters(line.spelling), Self.hasVowelLetter(line.spelling),
                    try await !snapshot.lookupAnswers(line.spelling)
                else {
                    return false
                }
            }
        }
        taken.insert(match)
        takenKeys.insert(match.key)
        return true
    }
}
