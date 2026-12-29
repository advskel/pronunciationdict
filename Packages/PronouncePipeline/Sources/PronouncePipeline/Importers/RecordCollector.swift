import PronounceKit

/// Gathers a source's pronunciations into one record for each spelling and kind, in the order
/// they first appear.
///
/// Two rows that read as the same pronunciation are joined and their tags united in first-seen
/// order, since a record holds a pronunciation once (REQ-REC-3), as the merge joins them across
/// sources (REQ-MRG-2).
internal struct RecordCollector {
    /// The spellings and kinds in the order they first appeared.
    private var order: [CollectedKey] = []

    /// The pronunciations of each spelling and kind, in order, with their tags.
    private var pronunciations: [CollectedKey: [CollectedPronunciation]] = [:]

    /// Adds one pronunciation.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation, already in the American English form.
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - tags: Its tags (P-ENT-3).
    internal mutating func add(
        _ ipa: AmericanIPA, spelling: String, kind: EntryKind, tags: [PronunciationTag]
    ) {
        let key = CollectedKey(spelling: spelling, kind: kind)
        var list = pronunciations[key] ?? []
        if list.isEmpty {
            order.append(key)
        }
        if let index = list.firstIndex(where: { collected in
            collected.ipa == ipa.text && collected.language.isAmericanEnglish
        }) {
            for tag in tags where !list[index].tags.contains(tag) {
                list[index].tags.append(tag)
            }
        } else {
            var unique: [PronunciationTag] = []
            for tag in tags where !unique.contains(tag) {
                unique.append(tag)
            }
            list.append(CollectedPronunciation(ipa: ipa.text, tags: unique))
        }
        pronunciations[key] = list
    }

    /// Adds one original-language pronunciation, labeled `original` (REQ-ENT-7, D-148).
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation, already checked as original-language IPA (`03` §6), or nil when
    ///     only the spelling is known (REQ-ENT-10).
    ///   - language: Its language.
    ///   - written: How that language writes the word (D-472).
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    internal mutating func addOriginal(
        _ ipa: OriginalIPA?,
        language: LanguageTag,
        written: NativeSpelling,
        spelling: String,
        kind: EntryKind
    ) {
        let key = CollectedKey(spelling: spelling, kind: kind)
        var list = pronunciations[key] ?? []
        if list.isEmpty {
            order.append(key)
        }
        let text = ipa?.text ?? ""
        guard !list.contains(where: { $0.ipa == text && $0.language == language }) else {
            return
        }
        list.append(
            CollectedPronunciation(
                ipa: text, language: language, written: written, tags: []))
        pronunciations[key] = list
    }

    /// Makes the records, rejecting any that breaks a rule of `04` (REQ-REC-1).
    ///
    /// - Returns: The records in order, and the spellings rejected with their reasons.
    internal func records() -> (records: [Record], rejects: [RejectedRow]) {
        var records: [Record] = []
        var rejects: [RejectedRow] = []
        for key in order {
            let list = (pronunciations[key] ?? []).map { pronunciation in
                pronunciation.language.isAmericanEnglish
                    ? RecordPronunciation(ipa: pronunciation.ipa, tags: pronunciation.tags)
                    : RecordPronunciation(
                        ipa: pronunciation.ipa,
                        language: pronunciation.language,
                        label: .original,
                        written: pronunciation.written
                    )
            }
            do {
                records.append(
                    try Record(spelling: key.spelling, kind: key.kind, pronunciations: list))
            } catch {
                rejects.append(
                    RejectedRow(
                        location: key.spelling, reason: .record(error), text: key.spelling))
            }
        }
        return (records, rejects)
    }
}
