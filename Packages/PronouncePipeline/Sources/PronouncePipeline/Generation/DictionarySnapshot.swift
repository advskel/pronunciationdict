import Foundation
import PronounceKit
import PronounceStore

/// What `gaps` reads from the last build: which search keys have an entry, the lookup's steps
/// 3 and 4 over them, and the canaries of each kind (REQ-GEN-1, REQ-GEN-2, D-317, D-319, D-324).
///
/// An entry only the AI answers give counts as none everywhere here, so that the lists are the
/// same before and after a rebuild (D-324, D-351).
internal struct DictionarySnapshot {
    /// The search keys that have an entry, an entry only `generated` gives counting as none
    /// (D-324).
    internal let keys: Set<String>

    /// The search keys that have a `name` entry, whoever gives it (REQ-GEN-1, D-470).
    internal let nameKeys: Set<String>

    /// The canaries that can be picked, for each kind (D-319).
    internal let canaries: [EntryKind: [Canary]]

    /// The dictionary.
    private let reader: DictionaryReader

    /// The lookup's matcher over every key but those whose entries only the AI answers give,
    /// for step 4 (D-317, D-351).
    private let matcher: KeyMatcher

    /// Whether an entry counts as none for `gaps`: none of its American pronunciations comes
    /// from a source other than `generated`, so one with only AI answers and a Wiktionary
    /// original counts too (D-324, D-351).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when only the AI answers give it an American pronunciation.
    internal static func isOnlyGenerated(_ entry: Entry) -> Bool {
        entry.isGeneratedOnly
    }

    /// The canary an entry makes, if any: one with an `en-US` pronunciation that two or more
    /// source families give, the AI answers and the pinyin table not counted (REQ-GEN-2, D-319).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The canary, or nil.
    internal static func canary(of entry: Entry) -> Canary? {
        let accepted = entry.pronunciations.filter { pronunciation in
            let families = Set(
                pronunciation.sources.filter { source in
                    source != PipelineConstants.generated && source != PipelineConstants.pinyin
                }
                .map { source in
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
    /// The keys left out are those whose entries all count as none: every key of an entry
    /// that only the AI answers give, its context's key and a place's alias included
    /// (REQ-IDX-1), unless another entry has the key too (D-351).
    ///
    /// - Parameters:
    ///   - url: The dictionary.
    ///   - answered: The search keys accepted chunks answer, the spelling keys of every entry
    ///     an AI answer can give.
    ///   - exampleKeys: The keys of the instructions' examples, never canaries (D-319).
    /// - Returns: The snapshot.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal static func read(url: URL, answered: Set<String>, exampleKeys: Set<String>)
        async throws(PipelineError) -> Self
    {
        do {
            let opened = try DictionaryReader(url: url)
            let rows = try await opened.searchKeys()
            let left = try await generatedOnlyKeys(
                in: opened, answered: answered.intersection(rows.map(\.key)))
            var keyList = SearchKeyList()
            // D-351: step 4 corrects to no key only the AI answers give, as step 3 builds from
            // no such entry.
            for row in rows where !left.contains(row.key) {
                try keyList.append(key: row.key, popularity: row.popularity, display: row.display)
            }
            let shownKeys = Set(rows.map(\.key)).subtracting(left)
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
                keys: shownKeys,
                nameKeys: try await opened.keys(ofKind: .name),
                canaries: pools,
                reader: opened,
                matcher: KeyMatcher(list: keyList)
            )
        } catch let error as PipelineError {
            throw error
        } catch {
            throw .unreadableFile(file: url.path, reason: "\(error)")
        }
    }

    /// The keys whose entries all count as none for `gaps` (D-324, D-351).
    ///
    /// An entry only the AI answers give has the spelling key of an AI answer, so the entries of
    /// those keys are read; each such entry's keys are then checked against every entry that
    /// has them.
    ///
    /// - Parameters:
    ///   - reader: The dictionary.
    ///   - answered: The keys accepted chunks answer that the dictionary has.
    /// - Returns: The keys.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private static func generatedOnlyKeys(in reader: DictionaryReader, answered: Set<String>)
        async throws(DictionaryReadError) -> Set<String>
    {
        var read: [String: [Entry]] = [:]
        var candidates: Set<String> = []
        for key in answered {
            let entries = try await reader.entries(forKey: key)
            read[key] = entries
            for entry in entries where isOnlyGenerated(entry) {
                // REQ-IDX-1: the spelling's keys, the context's, and a US place's alias.
                candidates.formUnion(EntryKey.keys(of: entry).map(\.key))
            }
        }
        var left: Set<String> = []
        for key in candidates {
            let entries: [Entry]
            if let known = read[key] {
                entries = known
            } else {
                entries = try await reader.entries(forKey: key)
            }
            if !entries.isEmpty, entries.allSatisfy(isOnlyGenerated) {
                left.insert(key)
            }
        }
        return left
    }

    /// Whether a name or phrase of two or more words has only known words, split at spaces and
    /// hyphens.
    ///
    /// - Parameters:
    ///   - spelling: The name or phrase.
    ///   - isKnown: Whether a word is known, by its search key.
    /// - Returns: True when each is.
    internal static func isWords(_ spelling: String, of isKnown: (String) -> Bool) -> Bool {
        let words = spelling.split { $0 == " " || $0 == "-" }
            .map { SpellingKeys.searchKey(String($0)) }
            .filter { !$0.isEmpty }
        return words.count > 1 && words.allSatisfy(isKnown)
    }

    /// Whether the lookup answers a word on its own, so that an AI entry would hide its answer
    /// (D-317): step 3 builds it from an entry, step 4 corrects it automatically, or the pinyin
    /// table says it (REQ-WF-7), each as PronounceKit decides it for the app's lookup too (D-354),
    /// over the entries and keys from sources other than the AI answers (D-351).
    ///
    /// - Parameter word: The word.
    /// - Returns: True when the lookup answers it.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal func lookupAnswers(_ word: String) async throws(PipelineError) -> Bool {
        if try await inflectionAnswers(word) {
            return true
        }
        // Step 4 (P-SRCH-5, P-SRCH-6, D-245, D-307, D-353).
        return matcher.correction(of: word).automatic != nil || PinyinReading(clearly: word) != nil
    }

    /// Whether step 3 of the lookup builds a word from an entry, as PronounceKit decides it for
    /// the app's lookup too (D-354), never from an entry only the AI answers give (D-317): a
    /// drug word such as *sulfates* is then not listed (D-386).
    ///
    /// - Parameter word: The word.
    /// - Returns: True when step 3 answers it.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal func inflectionAnswers(_ word: String) async throws(PipelineError) -> Bool {
        var bases: [(base: InflectionBase, entries: [Entry])] = []
        do {
            for base in InflectionBase.candidates(of: word) {
                bases.append(
                    (base, try await reader.entries(forKey: SpellingKeys.searchKey(base.text))))
            }
        } catch {
            throw .unreadableFile(file: PipelineConstants.dictionaryPath, reason: "\(error)")
        }
        // Step 3 (REQ-WF-1, D-244), never from an entry only the AI answers give (D-317).
        let built = await WordForms.inflection(of: word, bases: bases) { true }
        return built != nil
    }

    /// Whether step 3 of the lookup builds a headword from another word (D-446), or the pinyin
    /// table says it (REQ-WF-7).
    ///
    /// One in capitals only is no form of a word: *COPD* is not the past tense of *cop*, nor
    /// *AAAS* the plural of *AAA* (D-461).
    ///
    /// - Parameter spelling: The headword, as Wiktionary writes it.
    /// - Returns: True when step 3 answers it, and rightly.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    internal func buildsHeadword(_ spelling: String) async throws(PipelineError) -> Bool {
        guard !SpellingForm.isCapitalsOnly(spelling) else {
            return false
        }
        // REQ-WF-7: a word that is clearly pinyin is said by the table.
        if PinyinReading(clearly: spelling) != nil {
            return true
        }
        return try await inflectionAnswers(spelling)
    }

    /// Whether a name or phrase of two or more words has only words the last build has, split at
    /// spaces and hyphens, so that the lookup builds it from them (D-386, D-446).
    ///
    /// - Parameter spelling: The name or phrase.
    /// - Returns: True for *Burger King* or *Coca-Cola*, false for *CeraVe* or *La Roche-Posay*.
    internal func isKnownWords(_ spelling: String) -> Bool {
        Self.isWords(spelling, of: keys.contains)
    }
}
