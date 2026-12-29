import PronounceKit
import PronounceStore

/// The names and phrases the lookup builds from their words (REQ-WF-5 to REQ-WF-10).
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
            let initials = word.initials
            if !initials.isEmpty, try await !isWritten(word) {
                words += initials
            } else {
                words += try await isKnown(word) ? [word] : word.pieces
            }
        }
        let parts = try await parts(of: words, guessingPinyin: guessingPinyin)
        guard let entry = WordForms.name(spelling: typed, parts: parts) else {
            return nil
        }
        var endsInRank = false
        if case .numeral(let numeral) = parts.last {
            endsInRank = numeral.isRank
        }
        return BuiltName(entry: entry, isChinese: false, endsInRank: endsInRank)
    }

    /// A single hyphenated name that has no entry, said from its parts when each of them is a name:
    /// *Sophie-Marie* (REQ-WF-10, D-520).
    ///
    /// - Parameter typed: The query as typed, words joined only by hyphens.
    /// - Returns: The name, or nil when it is one word or some part is no name.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    internal func doubleName(of typed: String) async throws(DictionaryReadError) -> BuiltName? {
        let pieces = NameWord.words(of: typed).flatMap(\.pieces)
        guard pieces.count > 1 else {
            return nil
        }
        var parts: [NamePart] = []
        for piece in pieces {
            let found = try await exact.entries(for: piece.text)
            guard let name = found.first(where: { $0.kind == .name && $0.isPlain }) else {
                return nil
            }
            parts.append(.word(name))
        }
        return WordForms.name(spelling: typed, parts: parts)
            .map { BuiltName(entry: $0, isChinese: false, endsInRank: false) }
    }

    /// What a name takes for each of its words.
    ///
    /// - Parameters:
    ///   - words: The words of the name, split at the hyphens of those that have no entry.
    ///   - guessingPinyin: Whether an unknown word may be said by the table of pinyin.
    /// - Returns: The parts, none of them when some word is unknown.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func parts(of words: [NameWord], guessingPinyin: Bool)
        async throws(DictionaryReadError) -> [NamePart]
    {
        var isBesideName = false
        for (index, word) in words.enumerated()
        where !isBesideName && !NameWord.isLittle(at: index, of: words)
            && !NameNumeral.isNumeral(word.text)
        {
            isBesideName = try await isOnlyName(word.text)
        }
        var parts: [NamePart] = []
        for index in words.indices {
            guard
                let part = try await part(
                    at: index, of: words, isBesideName: isBesideName, guessingPinyin: guessingPinyin
                )
            else {
                return []
            }
            parts.append(part)
        }
        return parts
    }

    /// Whether an entry is written as initials are, each with its period: *B.B.*, but neither *C's*
    /// for "c.s." nor CMUdict's *c.s*, which is SEEZ, the plural of the letter (D-521).
    ///
    /// - Parameter word: The initials.
    /// - Returns: True when one is.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func isWritten(_ word: NameWord) async throws(DictionaryReadError) -> Bool {
        try await exact.sortedEntries(for: word.text).contains { entry in
            entry.isPlain && entry.spelling.last.map(SpellingKeys.isPeriod) == true
        }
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
    ///   - isBesideName: Whether one of the words is only a name.
    ///   - guessingPinyin: Whether an unknown word may be said by the table of pinyin.
    /// - Returns: The part, or nil for an unknown word.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func part(
        at index: Int, of words: [NameWord], isBesideName: Bool, guessingPinyin: Bool
    ) async throws(DictionaryReadError) -> NamePart? {
        let word = words[index].text
        if let numeral = try await numeral(at: index, of: words) {
            return numeral
        }
        // REQ-WF-9: *henry* is the king's name before a rank, though it is a unit too.
        if index + 1 < words.count, NameNumeral(at: index + 1, of: words) != nil,
            let bearer = try await bearerOfRank(word)
        {
            return .word(bearer)
        }
        // REQ-WF-8: *De* and *La* are the little words, not the name and the city.
        if NameWord.isLittle(at: index, of: words),
            let little = try await part(for: word.lowercased())
        {
            return .little(little)
        }
        // REQ-WF-5, D-517: the *Gal* of *Gal Gadot* is the name.
        if isBesideName, let name = try await name(spelled: word) {
            let popularity = try await reader.popularity(ofKey: SpellingKeys.searchKey(word))
            if NameWord.isName(word, as: name, popularity: popularity) {
                return .word(name)
            }
        }
        if let known = try await part(for: word) {
            return .word(known)
        }
        if let derived = try await inflection(of: word, skipsGeneratedOnly: { false }) {
            return .word(derived)
        }
        return guessingPinyin ? PinyinReading.guess(of: word).map(NamePart.word) : nil
    }

    /// The rank or the number that a Roman numeral among the words is (REQ-WF-9, D-511): after a
    /// name of a person the rank, after any other word the number.
    ///
    /// - Parameters:
    ///   - index: The word's place.
    ///   - words: The words.
    /// - Returns: The part; a name for one typed as a name is, *David Xi*; nil for no numeral.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func numeral(at index: Int, of words: [NameWord])
        async throws(DictionaryReadError) -> NamePart?
    {
        guard index > 0 else {
            return nil
        }
        let word = words[index].text
        let before = words[index - 1].text
        let isRank = try await bearerOfRank(before) != nil
        let numeral =
            isRank ? NameNumeral(at: index, of: words) : NameNumeral(numberAt: index, of: words)
        guard let numeral else {
            return nil
        }
        if NameNumeral.isWrittenAsName(word), let name = try await name(spelled: word) {
            let followsFirstName = try await isFirstName(before)
            if isRank || (followsFirstName && !name.isNameFromAIAlone) {
                return .word(name)
            }
        }
        return .numeral(numeral)
    }

    /// Whether a word that is mainly another is typed as a first name, before a numeral that is
    /// typed as a last name: the *Grace* of *Grace Xi*, but not *Phase* (REQ-WF-9, D-511).
    ///
    /// - Parameter word: The word before the numeral, as typed.
    /// - Returns: True when it has one capital and a source gives a name so.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func isFirstName(_ word: String) async throws(DictionaryReadError) -> Bool {
        guard NameNumeral.isWrittenAsName(word), let name = try await name(spelled: word) else {
            return false
        }
        return !name.isNameFromAIAlone
    }

    /// The entry a word takes before a rank: its name, when it is mainly a name or a person, or one
    /// of P-WF-6 (REQ-WF-9, D-511).
    ///
    /// - Parameter word: The word before the numeral, as typed.
    /// - Returns: The entry; nil for *phase* and *Mark*, after which a numeral is a number.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func bearerOfRank(_ word: String) async throws(DictionaryReadError) -> Entry? {
        let found = try await exact.sortedEntries(for: word)
        let isBearer = found.first.map { [.name, .person].contains($0.kind) } == true
        guard isBearer || NameNumeral.isRegnalName(word) else {
            return nil
        }
        return found.first { $0.kind == .name && $0.isPlain } ?? found.first
    }

    /// The plain `name` entry spelled as a word, but for its capitals, and for its accents when the
    /// word has none (D-460, D-517).
    ///
    /// - Parameter word: The word as typed.
    /// - Returns: The entry, or nil.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func name(spelled word: String) async throws(DictionaryReadError) -> Entry? {
        try await exact.sortedEntries(for: word).first { entry in
            entry.kind == .name && entry.isPlain
                && SpellingKeys.sameIgnoringCase(
                    SpellingKeys.compared(entry.spelling, with: word), word)
        }
    }

    /// Whether a word is only a name, as *Gadot* is and *Grace* is not: its first plain entry is a
    /// `name`, and none is a `word` (REQ-WF-5, D-517).
    ///
    /// - Parameter word: The word as typed.
    /// - Returns: True when it is.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    private func isOnlyName(_ word: String) async throws(DictionaryReadError) -> Bool {
        let plain = try await exact.sortedEntries(for: word).filter(\.isPlain)
        return plain.first?.kind == .name && !plain.contains { $0.kind == .word }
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
