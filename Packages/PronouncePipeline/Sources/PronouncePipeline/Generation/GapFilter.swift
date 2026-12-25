import PronounceKit
import PronounceStore

/// Decides which lines of a list `gaps` lists (REQ-GEN-1, REQ-GEN-6, D-316, D-317, D-323,
/// D-324, D-345, D-352).
internal struct GapFilter {
    /// The last build.
    private let snapshot: DictionarySnapshot

    /// The last build, read for the place entries of a context (D-352).
    private let dictionary: DictionaryReader

    /// The search keys accepted chunks answer, in any list (D-323).
    private let acceptedKeys: Set<String>

    /// The search keys accepted chunks answer as a `name`, in any list (D-470).
    private let acceptedNames: Set<String>

    /// The search keys of the names that people bear on Wikidata (D-470), for `world-names`.
    internal var borneNames: Set<String> = []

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
    ///   - dictionary: The last build, opened to read entries by key.
    ///   - accepted: The accepted chunks.
    ///   - pending: The lines of the chunks waiting for answers.
    internal init(
        snapshot: DictionarySnapshot,
        dictionary: DictionaryReader,
        accepted: AcceptedChunks,
        pending: [GapLine]
    ) {
        self.snapshot = snapshot
        self.dictionary = dictionary
        acceptedKeys = accepted.answeredKeys
        acceptedNames = accepted.nameKeys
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
    /// accepted chunk answers its spelling and context, or when its context is that of a place
    /// entry from a source other than the AI answers (D-352); a name, a word, or a feature
    /// (D-389) is not when an accepted chunk of any list answers its spelling (REQ-GEN-6,
    /// D-323). A word is not when it has anything but letters that fold to a to z or no vowel
    /// letter, or the lookup answers it (D-317, D-345). A drug word is not when step 3 builds
    /// it, and a brand, feature, food, fiction, or notable name of several words is not when the
    /// last build has every word (D-386, D-389); a headword is not in either case (D-446).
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
        if list == .worldNames {
            return takesName(line)
        }
        guard !match.key.isEmpty, !snapshot.keys.contains(match.key), !taken.contains(match)
        else {
            return false
        }
        if list == .places {
            guard !acceptedMatches.contains(match), try await !hasSourcedPlace(line.context)
            else {
                return false
            }
        } else {
            guard !acceptedKeys.contains(match.key), !takenKeys.contains(match.key) else {
                return false
            }
            guard try await keepsByListRule(line, list: list) else {
                return false
            }
        }
        taken.insert(match)
        takenKeys.insert(match.key)
        return true
    }

    /// Whether a line of `world-names` is listed, and if so marks it taken (D-470).
    ///
    /// A name that people bear is, when its spelling has no `name` entry, one that is only
    /// something else included (*Dieter*, *He*); any other name when its spelling has no entry at
    /// all. A name of several words that the dictionary, an accepted chunk, or this list has is
    /// left to the lookup (D-386).
    ///
    /// - Parameter line: The line.
    /// - Returns: True when it is listed.
    private mutating func takesName(_ line: GapLine) -> Bool {
        let key = line.match.key
        let known = [snapshot.keys, acceptedKeys, takenKeys]
        let isKnown = { (key: String) in known.contains { $0.contains(key) } }
        guard !key.isEmpty, !snapshot.nameKeys.contains(key), !acceptedNames.contains(key),
            !takenKeys.contains(key), borneNames.contains(key) || !isKnown(key),
            !DictionarySnapshot.isWords(line.spelling, of: isKnown)
        else {
            return false
        }
        taken.insert(line.match)
        takenKeys.insert(key)
        return true
    }

    /// Whether a spelling of a list other than the places passes that list's own rule: a word
    /// with only letters that fold to a to z and a vowel letter that the lookup does not answer
    /// (D-317, D-345), a drug word step 3 does not build, a brand, feature, food, fiction, or
    /// notable name not made of known words (D-386, D-389), a word of a longer fictional name
    /// that is not (D-403), or a headword that neither step 3 nor known words give (D-446).
    ///
    /// - Parameters:
    ///   - line: The line.
    ///   - list: Its list.
    /// - Returns: True when it passes.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    private func keepsByListRule(_ line: GapLine, list: GapList) async throws(PipelineError)
        -> Bool
    {
        let spelling = line.spelling
        switch list {
        case .words:
            guard Self.isPlainLetters(spelling), Self.hasVowelLetter(spelling) else {
                return false
            }
            return try await !snapshot.lookupAnswers(spelling)

        case .drugs:
            // D-386: a form step 3 builds, such as *sulfates*, but not step 4's correction,
            // which could take a brand for a word (*Cortef* for *Cortez*).
            return try await !snapshot.inflectionAnswers(spelling)

        case .brands, .features, .food, .fiction, .notableNames:
            // D-386, D-389: a name of words the dictionary has, such as *Burger King*, is left
            // to the lookup, which builds it from its words.
            return !snapshot.isKnownWords(spelling)

        case .fictionalNames:
            // D-403: *Canned-Food* of a longer name is two words; *Two-Face* is a name.
            return line.detail.isEmpty || !snapshot.isKnownWords(spelling)

        case .headwords:
            // D-446: not a phrase of words the last build has, nor a form step 3 builds; step 4's
            // correction would take a rare word for another, as it would a drug's.
            guard !snapshot.isKnownWords(spelling) else {
                return false
            }
            return try await !snapshot.buildsHeadword(spelling)

        case .places, .surnames, .givenNames, .worldNames:
            return true
        }
    }

    /// Whether the last build has a place entry with this context that a source other than the
    /// AI answers gives, such as Wikipedia's *Melle*, "New Melle, Missouri" (D-352).
    ///
    /// - Parameter context: A place line's context, "<Name>, <State>".
    /// - Returns: True when such an entry exists.
    /// - Throws: `PipelineError.unreadableFile` when the dictionary cannot be read.
    private func hasSourcedPlace(_ context: String) async throws(PipelineError) -> Bool {
        let entries: [Entry]
        do {
            // An entry's context is one of its keys (REQ-IDX-1), so the context's key finds it.
            entries = try await dictionary.entries(forKey: SpellingKeys.searchKey(context))
        } catch {
            throw .unreadableFile(file: PipelineConstants.dictionaryPath, reason: "\(error)")
        }
        // D-351's reading of "from another source": an American pronunciation not only from
        // `generated`, so an AI answer with a Wiktionary original is no sourced place (R4).
        return entries.contains { entry in
            entry.kind == .place && entry.context == context && !entry.isGeneratedOnly
        }
    }
}
