import PronounceKit

/// Finds a Wiktionary entry's original-language pronunciation (A-8, D-148 to D-151).
internal enum WiktionaryOriginal {
    /// What was found for one spelling and kind.
    internal enum Outcome {
        /// No original applies.
        case absent

        /// An original, checked, with its language and the source word, which is how that
        /// language writes it (D-472); without a sound for a Japanese word none of whose readings
        /// says the spelling.
        case found(OriginalIPA?, LanguageTag, NativeSpelling)

        /// An original was found but refused, with the row to log.
        case refused(RejectedRow)
    }

    /// Finds the original of one spelling and kind.
    ///
    /// The link is the first one in the word's first or only etymology. Its source word must
    /// have the spelling's search key or be romanized to it, in the link or in its own entry;
    /// the original is the first transcription of that entry (D-148, D-149), and of a Japanese word
    /// the first that says the spelling: 大根 is *daikon* and also *ōne*. It is checked as
    /// original-language IPA and its language as an original language (`03` §6, D-151), its code
    /// made BCP 47 through P-SRC-1 or refused (D-219).
    ///
    /// - Parameters:
    ///   - key: The spelling and kind.
    ///   - readings: Its entries, in the file's order.
    ///   - sources: The source words found.
    /// - Returns: The outcome.
    internal static func find(
        for key: CollectedKey,
        in readings: [WiktionaryReading],
        sources: [WiktionaryTarget: WiktionarySourceWord]
    ) -> Outcome {
        guard let link = readings.first(where: { $0.isFirstEtymology && $0.link != nil })?.link
        else {
            return .absent
        }
        let lookups = WiktionaryTarget.lookups(of: link)
        guard let target = lookups.first(where: { sources[$0] != nil }),
            let source = sources[target], let first = source.ipa
        else {
            return .absent
        }
        let searchKey = SpellingKeys.searchKey(key.spelling)
        let spellings = [link.word] + link.romanizations + source.romanizations
        guard spellings.contains(where: { SpellingKeys.searchKey($0) == searchKey }) else {
            return .absent
        }
        let location = "\(key.spelling) < \(target.language):\(target.word)"
        // Without a sound that says the spelling, a Japanese word has its writing alone.
        let chosen = transcription(of: source, first: first, for: key.spelling, in: target)
        let written = chosen ?? ""
        guard chosen == nil || WiktionaryImporter.undelimited(written) != nil else {
            return .absent
        }
        let ipa: OriginalIPA?
        do {
            ipa = try WiktionaryImporter.undelimited(written).map(OriginalIPA.init)
        } catch {
            return .refused(
                RejectedRow(location: location, reason: .originalIPA(error), text: written))
        }
        // D-219: only a BCP 47 code is stored, through P-SRC-1's table.
        guard let code = WiktionaryLanguage.standard(target.language) else {
            return .refused(
                RejectedRow(
                    location: location,
                    reason: .nonstandardLanguage(target.language),
                    text: written
                ))
        }
        guard let language = LanguageTag(code) else {
            return .refused(
                RejectedRow(
                    location: location, reason: .originalLanguage(target.language), text: written))
        }
        let spelling = NativeSpelling.simplified(target.word, language: language)
        guard isStored(ipa, language: language, written: spelling, of: key)
        else {
            return .refused(
                RejectedRow(
                    location: location, reason: .originalLanguage(target.language), text: written))
        }
        return .found(ipa, language, spelling)
    }

    /// The transcription of a source word that is the original's.
    ///
    /// - Parameters:
    ///   - source: What its entries give.
    ///   - first: Its first transcription.
    ///   - spelling: The English spelling.
    ///   - target: The source word.
    /// - Returns: The first; in Japanese the first that says the spelling, or nil when none does.
    private static func transcription(
        of source: WiktionarySourceWord,
        first: String,
        for spelling: String,
        in target: WiktionaryTarget
    ) -> String? {
        target.language == JapaneseReading.language
            ? JapaneseReading.choose(
                from: source.readings, saying: spelling, written: target.word) : first
    }

    /// Whether a record can hold an original.
    ///
    /// - Parameters:
    ///   - ipa: Its sound, if any.
    ///   - language: Its language.
    ///   - spelling: Its spelling.
    ///   - key: The spelling and kind of the record.
    /// - Returns: False when it breaks a rule of `04`.
    private static func isStored(
        _ ipa: OriginalIPA?,
        language: LanguageTag,
        written spelling: NativeSpelling,
        of key: CollectedKey
    ) -> Bool {
        let pronunciation = RecordPronunciation(
            ipa: ipa?.text ?? "", language: language, label: .original, written: spelling)
        let record = try? Record(
            spelling: key.spelling, kind: key.kind, pronunciations: [pronunciation])
        return record != nil
    }
}
