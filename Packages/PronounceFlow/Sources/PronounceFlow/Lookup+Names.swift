import PronounceKit
import PronounceStore

/// The names and phrases the lookup builds from their words (REQ-WF-5 to REQ-WF-9).
extension Lookup {
    /// A name or phrase made of known words, each found exactly, as `part(for:)` picks its entry,
    /// or by inflection (REQ-WF-5, D-248, D-418), or a Chinese name (REQ-WF-7, D-488).
    ///
    /// It needs no key list, so it is built also when the list failed to load (D-278).
    ///
    /// - Parameters:
    ///   - typed: The query as typed.
    ///   - guessingPinyin: Whether a word without an entry that is clearly pinyin is said by the
    ///     table though the other words are no Chinese names.
    /// - Returns: The name, or nil when some word is unknown or there is only one.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func name(of typed: String, guessingPinyin: Bool) async throws(DictionaryReadError)
        -> BuiltName?
    {
        let whole = NameWord.words(of: typed)
        guard whole.count > 1 else {
            return nil
        }
        let chinese = try await chineseParts(of: whole, typed: typed)
        if let entry = WordForms.name(spelling: typed, parts: chinese) {
            return BuiltName(entry: entry, isChinese: true, endsInRank: false)
        }
        var words: [NameWord] = []
        for word in whole {
            words += try await isKnown(word) ? [word] : word.pieces
        }
        var parts: [NamePart] = []
        for index in words.indices {
            let previous = parts.last
            guard
                let part = try await part(
                    at: index, of: words, after: previous, guessingPinyin: guessingPinyin)
            else {
                return nil
            }
            parts.append(part)
        }
        guard let entry = WordForms.name(spelling: typed, parts: parts) else {
            return nil
        }
        var endsInRank = false
        if case .numeral = parts.last {
            endsInRank = true
        }
        return BuiltName(entry: entry, isChinese: false, endsInRank: endsInRank)
    }

    /// Whether a word is looked up whole: it has no hyphen, or it has an entry or is a form of one
    /// that has; any other is split at its hyphens (D-491).
    ///
    /// - Parameter word: The word.
    /// - Returns: False for *Chan-wook*.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func isKnown(_ word: NameWord) async throws(DictionaryReadError) -> Bool {
        guard word.pieces.count > 1 else {
            return true
        }
        if try await part(for: word.text) != nil {
            return true
        }
        let derived = try await inflection(of: word.text) { false }
        return derived != nil
    }

    /// What a name takes for one of its words.
    ///
    /// - Parameters:
    ///   - index: The word's place.
    ///   - words: The words of the name, split at the hyphens of those that have no entry.
    ///   - previous: What it took for the word before.
    ///   - guessingPinyin: Whether an unknown word may be said by the table of pinyin.
    /// - Returns: The part, or nil for an unknown word.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func part(
        at index: Int, of words: [NameWord], after previous: NamePart?, guessingPinyin: Bool
    ) async throws(DictionaryReadError) -> NamePart? {
        let word = words[index].text
        // REQ-WF-9: only after a name is it a rank, not in "final fantasy vii".
        if previous?.isName == true, let numeral = NameNumeral(at: index, of: words) {
            return .numeral(numeral)
        }
        // REQ-WF-8: *De* and *La* are the little words, not the name and the city.
        if NameWord.isLittle(at: index, of: words),
            let little = try await part(for: word.lowercased())
        {
            return .little(little)
        }
        if let known = try await part(for: word) {
            return .word(known)
        }
        if let derived = try await inflection(of: word, skipsGeneratedOnly: { false }) {
            return .word(derived)
        }
        return guessingPinyin ? PinyinReading.guess(of: word).map(NamePart.word) : nil
    }

    /// The parts of a name whose words are all Chinese names (REQ-WF-7, D-488), a word without an
    /// entry that is clearly pinyin counting as one.
    ///
    /// The first word's own first sound must be the table's, since *Ben Chen* and *Dan Lin* are
    /// Americans; and of a query in small letters some word must be mainly a name: "liu bang", but
    /// not "she ran".
    ///
    /// - Parameters:
    ///   - words: The words, a hyphenated one whole.
    ///   - typed: The query as typed.
    /// - Returns: The parts, or none when it is no Chinese name.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func chineseParts(of words: [NameWord], typed: String)
        async throws(DictionaryReadError) -> [NamePart]
    {
        var parts: [NamePart] = []
        var isMainlyName = typed != typed.lowercased()
        for word in words {
            let found = try await exact.sortedEntries(for: word.text)
            let guess = found.isEmpty ? PinyinReading.guess(of: word.text) : nil
            guard let name = guess ?? found.first(where: { $0.pinyinPronunciation != nil }) else {
                return []
            }
            if parts.isEmpty, guess == nil {
                let own = found.first { $0.kind == .name && $0.isPlain }
                let first = own?.pronunciations.first(where: \.language.isAmericanEnglish)
                guard first?.sources.contains(.pinyin) == true else {
                    return []
                }
            }
            isMainlyName = isMainlyName || guess != nil || found.first?.kind == .name
            parts.append(.chinese(name))
        }
        return isMainlyName ? parts : []
    }
}
