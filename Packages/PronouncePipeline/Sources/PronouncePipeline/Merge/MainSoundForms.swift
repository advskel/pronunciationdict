import PronounceKit

/// Gives the forms and phrases that have an entry of their own the main sounds of the word in them:
/// *pecans*, *grocery store* (REQ-MRG-18, D-541).
///
/// The lookup builds such a form with every main sound (REQ-WF-11), but an entry comes first.
internal struct MainSoundForms {
    /// The mark of the main stress.
    private static let main = "ˈ"

    /// The mark of a secondary stress.
    private static let secondary = "ˌ"

    /// What parts the words of a phrase.
    private static let separators: Set<Character> = [" ", "-"]

    /// The words with their main sounds, by spelling.
    internal let words: [String: [Pronunciation]]

    /// A word's sound with the stress that another one has in the same place.
    ///
    /// - Parameters:
    ///   - sound: The sound.
    ///   - place: What stood there.
    /// - Returns: The sound; one of one syllable gets the mark that the other begins with.
    private static func stressed(_ sound: String, as place: String) -> String {
        guard sound.contains(main) else {
            let mark = [main, secondary].first(where: place.hasPrefix) ?? ""
            return mark + sound
        }
        return place.contains(main)
            ? sound : sound.replacing(secondary, with: "").replacing(main, with: secondary)
    }

    /// An entry with some sounds first, each called common.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - sounds: The sounds; the entry's own is taken where it has one.
    /// - Returns: The entry, its other sounds after them.
    /// - Throws: `EntryError` when a sound breaks a rule.
    internal static func leading(_ entry: Entry, with sounds: [Pronunciation])
        throws(EntryError) -> Entry
    {
        var all: [Pronunciation] = []
        for sound in sounds {
            let own = entry.pronunciations.first { $0.ipa == sound.ipa } ?? sound
            all.append(try own.with(label: .common, note: own.note))
        }
        for own in entry.pronunciations where !sounds.contains(where: { $0.ipa == own.ipa }) {
            all.append(own.label == .common ? try own.with(label: .also, note: own.note) : own)
        }
        return try entry.with(pronunciations: all)
    }

    /// The main sounds of a form, such as a plural.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The sounds; none when it is no form of one of the words, or is said as none of
    ///   them is: *enveloped* comes from *envelop*.
    private func inflected(_ entry: Entry) -> [Pronunciation] {
        let own = entry.pronunciations.map(\.ipa)
        for base in InflectionBase.candidates(of: entry.spelling) {
            guard let sounds = words[base.text] else {
                continue
            }
            let built = sounds.compactMap { WordForms.inflected($0, ending: base.ending) }
            let known = built.filter { own.contains($0.ipa) }
            guard !known.isEmpty else {
                continue
            }
            // A verb's form keeps its own order: *routing* is not said as *route* is.
            guard base.ending != .plural, known.count == built.count else {
                return built
            }
            return own.compactMap { ipa in built.first { $0.ipa == ipa } }
        }
        return []
    }

    /// The main sounds of a phrase: its first sound with each main sound of the word in its place.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The sounds; none when it has none of the words, or more than one, when its sound
    ///   has not as many words as it has, or when only the AI says it, whose warning it keeps.
    private func phrased(_ entry: Entry) -> [Pronunciation] {
        let parts = entry.spelling.split(whereSeparator: Self.separators.contains)
            .map(String.init)
        guard parts.count > 1,
            let first = entry.pronunciations.first(where: \.language.isAmericanEnglish),
            first.label != .aiAnswer
        else {
            return []
        }
        let places = parts.indices.filter { words[parts[$0]] != nil }
        let said = first.ipa.split(separator: " ").map(String.init)
        guard let place = places.first, places.count == 1, said.count == parts.count else {
            return []
        }
        return (words[parts[place]] ?? []).compactMap { sound in
            var whole = said
            whole[place] = Self.stressed(sound.ipa, as: said[place])
            return try? Pronunciation(
                ipa: whole.joined(separator: " "),
                language: .americanEnglish,
                label: .common,
                sources: sound.sources,
                confidence: min(sound.confidence, first.confidence),
                reviewed: sound.reviewed && first.reviewed
            )
        }
    }

    /// An entry with the main sounds of the word that it is a form of, or that is in it.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The entry; as it was when it is neither, or a sound breaks a rule.
    internal func apply(to entry: Entry) -> Entry {
        guard entry.kind == .word, entry.context.isEmpty, words[entry.spelling] == nil else {
            return entry
        }
        let form = inflected(entry)
        let sounds = form.isEmpty ? phrased(entry) : form
        return sounds.isEmpty ? entry : (try? Self.leading(entry, with: sounds)) ?? entry
    }
}
