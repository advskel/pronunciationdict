/// Chooses the sounds of an English Wiktionary entry that become American pronunciations (A-7,
/// D-140): those tagged US or General American; where there are none, the untagged ones without
/// a note; never one only for another accent, nor one a qualifier skips.
internal enum WiktionarySelection {
    /// The delimiter of a transcription Wiktionary writes as phonemic (`05` §3).
    private static let slash: Character = "/"

    /// The chosen sounds of an entry, and the rows rejected or skipped on the way.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - location: Where it is, for the log.
    /// - Returns: The chosen sounds, in order, and the rejected rows.
    internal static func choose(_ entry: WiktionaryEntry, location: String)
        -> (sounds: [WiktionarySound], rejects: [RejectedRow])
    {
        var rejects: [RejectedRow] = []
        var usable: [WiktionarySound] = []
        for sound in entry.sounds {
            guard let ipa = sound.ipa, isPhonemic(ipa) else {
                continue
            }
            if let unknown = sound.tags.first(where: { !isKnown($0) }) {
                rejects.append(
                    RejectedRow(location: location, reason: .unknownTag(unknown), text: ipa))
                continue
            }
            if let qualifier = sound.tags.first(where: WiktionaryTags.skipped.contains) {
                rejects.append(
                    RejectedRow(location: location, reason: .qualifier(qualifier), text: ipa))
                continue
            }
            if let partOfSpeech = limitedPartOfSpeech(of: sound), partOfSpeech != entry.pos {
                // A sound limited to another part of speech belongs to that part's entry.
                continue
            }
            usable.append(sound)
        }
        let american = usable.filter { $0.tags.contains(where: WiktionaryTags.american.contains) }
        if !american.isEmpty {
            return (american, rejects)
        }
        let untagged = usable.filter { sound in
            !sound.tags.contains(where: WiktionaryTags.otherAccents.contains)
        }
        for sound in untagged where sound.note != nil {
            rejects.append(
                RejectedRow(location: location, reason: .notedUntagged, text: sound.ipa ?? ""))
        }
        let chosen = untagged.filter { $0.note == nil }
        if chosen.isEmpty, untagged.isEmpty, let first = usable.first {
            rejects.append(
                RejectedRow(location: location, reason: .otherAccentOnly, text: first.ipa ?? ""))
        }
        return (chosen, rejects)
    }

    /// Whether a transcription is written between slashes, as `05` §3 reads them.
    ///
    /// - Parameter ipa: The transcription.
    /// - Returns: True for `/…/`.
    internal static func isPhonemic(_ ipa: String) -> Bool {
        ipa.count > 1 && ipa.first == slash && ipa.last == slash
    }

    /// Whether a tag is in one of the lists of `WiktionaryTags` (REQ-IMP-2).
    ///
    /// - Parameter tag: The tag.
    /// - Returns: True when the importer knows it.
    private static func isKnown(_ tag: String) -> Bool {
        WiktionaryTags.american.contains(tag) || WiktionaryTags.otherAccents.contains(tag)
            || WiktionaryTags.skipped.contains(tag) || WiktionaryTags.neutral.contains(tag)
    }

    /// The part of speech a sound's tags limit it to, as Wiktionary names it (D-142).
    ///
    /// - Parameter sound: The sound.
    /// - Returns: The part of speech, or nil when the sound is for every one.
    private static func limitedPartOfSpeech(of sound: WiktionarySound) -> String? {
        sound.tags.lazy.compactMap { WiktionaryTags.partOfSpeechTags[$0] }.first
    }
}
