import PronounceKit

/// The entries as the review knows them, and the way back (REQ-REV-5, D-492).
///
/// An accepted answer of the review names a sound by its text, and about 740,000 were given before
/// a syllable could begin with a pair such as ts or shy where its source marks it. So the review
/// is applied to the entries in the older form, and each sound it leaves then gets its own text
/// back.
internal struct PartedCuts {
    /// The text of each sound whose mark moved, by its search key and its older text.
    private var texts: [String: [String: String]] = [:]

    /// The entry with some of its pronunciations written otherwise.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - texts: The new text of each that changes, by its text.
    /// - Returns: The entry; as it was where a rule of `04` §1 forbids the change, as when it has
    ///   the new text already.
    private static func rewritten(_ entry: Entry, by texts: [String: String]) -> Entry {
        let isChanged = entry.pronunciations.contains { sound in
            sound.language.isAmericanEnglish && texts[sound.ipa] != nil
        }
        guard isChanged,
            let sounds = try? entry.pronunciations.map({ sound in
                guard sound.language.isAmericanEnglish, let text = texts[sound.ipa] else {
                    return sound
                }
                return try sound.with(ipa: text)
            })
        else {
            return entry
        }
        return (try? entry.with(pronunciations: sounds)) ?? entry
    }

    /// The entries with every sound in the older form, which it remembers.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The entries, in the same order.
    internal mutating func parted(_ entries: [Entry]) -> [Entry] {
        entries.map { entry in
            var own: [String: String] = [:]
            for sound in entry.pronunciations {
                guard let ipa = sound.americanIPA else {
                    continue
                }
                let older = ipa.withPairsParted(
                    form: sound.keepsVowelsBeforeR ? .keepingVowelsBeforeR : .generalAmerican)
                if older != ipa {
                    own[ipa.text] = older.text
                }
            }
            guard !own.isEmpty else {
                return entry
            }
            let key = SpellingKeys.searchKey(entry.spelling)
            for (text, older) in own {
                texts[key, default: [:]][older] = text
            }
            return Self.rewritten(entry, by: own)
        }
    }

    /// The entries with every sound's own text back.
    ///
    /// - Parameter entries: The entries the review made of those that `parted(_:)` gave.
    /// - Returns: The entries, in the same order.
    internal func restored(_ entries: [Entry]) -> [Entry] {
        entries.map { entry in
            texts[SpellingKeys.searchKey(entry.spelling)].map { own in
                Self.rewritten(entry, by: own)
            } ?? entry
        }
    }
}
