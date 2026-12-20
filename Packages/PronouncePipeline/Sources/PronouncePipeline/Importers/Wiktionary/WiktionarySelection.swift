import Foundation
import PronounceKit

/// Chooses the sounds of an English Wiktionary entry that become American pronunciations (A-7,
/// D-140, D-217, D-218, D-232): those tagged US or General American and no region of the US,
/// nor only a merger besides; where the entry has no sound tagged US or General American at
/// all, the untagged ones without a note; never one only for another accent, nor one a
/// qualifier skips.
internal enum WiktionarySelection {
    /// A sound that passed the tag checks, with the transcription to read.
    private typealias Usable = (sound: WiktionarySound, ipa: String)

    /// How a sound's `ipa` is written.
    private enum Transcription {
        /// Opened with a slash, but neither `/…/` nor `/…/ […]`, which is rejected (R2-28).
        case malformed

        /// Between slashes, or `/…/ […]`: the slashed part.
        case phonemic(String)

        /// Anything else, such as a phonetic `[…]`, which is not read.
        case phonetic
    }

    /// The delimiter of a transcription Wiktionary writes as phonemic (`05` §3).
    private static let slash: Character = "/"

    /// The delimiter that opens a phonetic transcription.
    private static let openingBracket: Character = "["

    /// The delimiter that closes a phonetic transcription.
    private static let closingBracket: Character = "]"

    /// The chosen sounds of an entry, and the rows rejected or skipped on the way.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - location: Where it is, for the log.
    /// - Returns: The chosen sounds, in order, and the rejected rows.
    internal static func choose(_ entry: WiktionaryEntry, location: String)
        -> (sounds: [WiktionaryChosenSound], rejects: [RejectedRow])
    {
        let checked = usableSounds(of: entry, location: location)
        var rejects = checked.rejects
        // D-217: any sound tagged US, read or not, ends the fallback to untagged ones.
        let hasAmerican = entry.sounds.contains { sound in
            sound.ipa != nil && sound.tags.contains(where: WiktionaryTags.american.contains)
        }
        guard hasAmerican else {
            let untagged = untaggedChoice(checked.usable, location: location)
            return (untagged.sounds, rejects + untagged.rejects)
        }
        let chosen = checked.usable.compactMap { sound, ipa -> WiktionaryChosenSound? in
            guard sound.tags.contains(where: WiktionaryTags.american.contains),
                !isAnotherAmericanAccent(sound.tags)
            else {
                return nil
            }
            // D-218, D-232: the note of a US-tagged sound is its usage, unless it only names
            // accent features.
            return WiktionaryChosenSound(ipa: ipa, tags: sound.tags, usage: usage(of: sound))
        }
        if chosen.isEmpty, let first = checked.usable.first {
            // D-217: the US-tagged sounds were all skipped, and the others are not taken.
            rejects.append(
                RejectedRow(location: location, reason: .americanSkipped, text: first.ipa))
        }
        return (chosen, rejects)
    }

    /// The sounds of an entry whose transcription and tags pass, and the rows rejected.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - location: Where it is, for the log.
    /// - Returns: The sounds with the transcription to read, and the rejected rows.
    private static func usableSounds(of entry: WiktionaryEntry, location: String)
        -> (usable: [Usable], rejects: [RejectedRow])
    {
        var rejects: [RejectedRow] = []
        var usable: [Usable] = []
        for sound in entry.sounds {
            guard let raw = sound.ipa else {
                continue
            }
            let ipa: String
            switch transcription(raw) {
            case .phonemic(let slashed):
                ipa = slashed

            case .malformed:
                rejects.append(
                    RejectedRow(location: location, reason: .malformedTranscription, text: raw))
                continue

            case .phonetic:
                continue
            }
            if let unknown = sound.tags.first(where: { !isKnown($0) }) {
                rejects.append(
                    RejectedRow(location: location, reason: .unknownTag(unknown), text: raw))
            } else if let qualifier = sound.tags.first(where: WiktionaryTags.skipped.contains) {
                rejects.append(
                    RejectedRow(location: location, reason: .qualifier(qualifier), text: raw))
            } else if let qualifier = skippingWord(inNoteOf: sound) {
                // D-361: a note with D-140's own words skips the sound as its tag would.
                rejects.append(
                    RejectedRow(location: location, reason: .qualifier(qualifier), text: raw))
            } else if let partOfSpeech = limitedPartOfSpeech(of: sound), partOfSpeech != entry.pos {
                // A sound limited to another part of speech belongs to that part's entry.
                continue
            } else {
                usable.append((sound, ipa))
            }
        }
        return (usable, rejects)
    }

    /// The untagged sounds without a note, for an entry with no sound tagged US (A-7, D-140).
    ///
    /// - Parameters:
    ///   - usable: The sounds that passed the tag checks.
    ///   - location: Where the entry is, for the log.
    /// - Returns: The chosen sounds and the rejected rows.
    private static func untaggedChoice(_ usable: [Usable], location: String)
        -> (sounds: [WiktionaryChosenSound], rejects: [RejectedRow])
    {
        var rejects: [RejectedRow] = []
        let untagged = usable.filter { sound, _ in
            !sound.tags.contains { tag in
                WiktionaryTags.otherAccents.contains(tag) || WiktionaryTags.mergers.contains(tag)
            }
        }
        var chosen: [WiktionaryChosenSound] = []
        for (sound, ipa) in untagged {
            if note(of: sound) == nil {
                chosen.append(WiktionaryChosenSound(ipa: ipa, tags: sound.tags, usage: nil))
            } else {
                rejects.append(
                    RejectedRow(location: location, reason: .notedUntagged, text: sound.ipa ?? ""))
            }
        }
        if untagged.isEmpty, let first = usable.first {
            rejects.append(
                RejectedRow(location: location, reason: .otherAccentOnly, text: first.ipa))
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

    /// The note of a sound as D-218 reads it: nil when it has none, or when it only names
    /// standard accents with General American among them.
    ///
    /// - Parameter sound: The sound.
    /// - Returns: The note, trimmed, or nil.
    internal static func note(of sound: WiktionarySound) -> String? {
        guard let text = sound.note?.trimmingCharacters(in: .whitespaces), !text.isEmpty else {
            return nil
        }
        let parts = parts(of: text)
        let namesOnlyAccents = parts.allSatisfy(WiktionaryTags.noteAccents.contains)
        if namesOnlyAccents, parts.contains(WiktionaryTags.generalAmericanNote) {
            return nil
        }
        return text
    }

    /// The first of D-140's words that a sound's note uses, which skips the sound (D-361).
    ///
    /// *library*'s "nonstandard, often stigmatized" gives "nonstandard". Words are compared in
    /// small letters, whole, between characters that are neither letters nor hyphens.
    ///
    /// - Parameter sound: The sound.
    /// - Returns: The word or phrase, as the note writes it in small letters, or nil.
    internal static func skippingWord(inNoteOf sound: WiktionarySound) -> String? {
        guard let note = sound.note?.lowercased() else {
            return nil
        }
        let words = note.split { !$0.isLetter && !SpellingKeys.isHyphen($0) }.map(String.init)
        if let word = words.first(where: WiktionaryTags.skippedNoteWords.contains) {
            return word
        }
        let phrase = WiktionaryTags.skippedNotePhrase
        let spaced = " " + words.joined(separator: " ") + " "
        return spaced.contains(" " + phrase + " ") ? phrase : nil
    }

    /// The usage of a US-tagged sound (D-218, D-232): its note, unless the note has none of a
    /// usage's words, each of its parts naming only an accent feature (a merger, rhotic,
    /// non-rhotic, and the like) or a standard accent (*abroad*, "without the cot–caught
    /// merger"; *advertise*, "rhotic").
    ///
    /// - Parameter sound: The sound.
    /// - Returns: The usage, such as "in Italy", or nil.
    internal static func usage(of sound: WiktionarySound) -> String? {
        guard let text = note(of: sound) else {
            return nil
        }
        let onlyFeatures = parts(of: text).allSatisfy { part in
            isAccentFeature(part) || WiktionaryTags.noteAccents.contains(part)
        }
        return onlyFeatures ? nil : text
    }

    /// The parts of a note, between commas and semicolons, each trimmed.
    ///
    /// - Parameter text: The note.
    /// - Returns: Its parts.
    private static func parts(of text: String) -> [String] {
        text.split(whereSeparator: WiktionaryTags.noteSeparators.contains).map { part in
            String(part).trimmingCharacters(in: WiktionaryTags.noteTrimmed)
        }
    }

    /// Whether a part of a note only names an accent feature (D-232): rhotic or non-rhotic, or
    /// with or without a merger, split, distinction, /æ/ raising, flapping, or yod-dropping,
    /// perhaps limited to a sound (*without /æ/ raising before /ɡ/*).
    ///
    /// - Parameter part: The part, trimmed.
    /// - Returns: True for a feature, such as "without the Mary–marry–merry merger".
    internal static func isAccentFeature(_ part: String) -> Bool {
        var rest = Substring(part)
        if let opening = WiktionaryTags.featureOpenings.first(where: { rest.hasPrefix($0) }) {
            rest = rest.dropFirst(opening.count)
        }
        if WiktionaryTags.featureNames.contains(String(rest)) {
            return true
        }
        var words = rest.split(separator: " ")
        // A feature limited to a sound: "/æ/ raising before /ɡ/".
        let context = WiktionaryTags.featureContextWords
        if words.count > context, words[words.count - context] == WiktionaryTags.featureContext {
            words.removeLast(context)
        }
        guard let last = words.last, words.count - 1 <= WiktionaryTags.featureNameWords else {
            return false
        }
        return WiktionaryTags.featureEndings.contains { last.hasSuffix($0) }
    }

    /// How a transcription is written (R2-28).
    ///
    /// - Parameter ipa: The transcription.
    /// - Returns: Its phonemic part, or whether it is malformed or phonetic.
    private static func transcription(_ ipa: String) -> Transcription {
        if isPhonemic(ipa) {
            return .phonemic(ipa)
        }
        guard ipa.first == slash else {
            return .phonetic
        }
        // `/…/ […]`: the phonemic form, then the phonetic one.
        let rest = ipa.dropFirst()
        guard let close = rest.firstIndex(of: slash) else {
            return .malformed
        }
        let phonetic = rest[rest.index(after: close)...].trimmingCharacters(in: .whitespaces)
        guard phonetic.first == openingBracket, phonetic.last == closingBracket,
            phonetic.dropFirst().dropLast().allSatisfy({ $0 != openingBracket && $0 != slash })
        else {
            return .malformed
        }
        return .phonemic(String(ipa[...close]))
    }

    /// Whether a sound tagged US is still another accent: it also names a region of the US, or
    /// its only tags besides US and General American are mergers (R2-27, D-140, D-218, D-232).
    ///
    /// - Parameter tags: The sound's tags.
    /// - Returns: True for another accent; false for *monitor*'s Atlantic-Canada,
    ///   General-American, cot-caught-merger.
    private static func isAnotherAmericanAccent(_ tags: [String]) -> Bool {
        if tags.contains(where: WiktionaryTags.americanRegions.contains) {
            return true
        }
        let others = tags.filter { !WiktionaryTags.american.contains($0) }
        if !others.isEmpty, others.allSatisfy(WiktionaryTags.mergers.contains) {
            return true
        }
        guard tags.contains(where: WiktionaryTags.directions.contains) else {
            return false
        }
        // A direction names a US region unless another country's accent is named too.
        return !tags.contains { tag in
            WiktionaryTags.otherAccents.contains(tag) && !WiktionaryTags.directions.contains(tag)
        }
    }

    /// Whether a tag is in one of the lists of `WiktionaryTags` (REQ-IMP-2).
    ///
    /// - Parameter tag: The tag.
    /// - Returns: True when the importer knows it.
    private static func isKnown(_ tag: String) -> Bool {
        WiktionaryTags.american.contains(tag) || WiktionaryTags.otherAccents.contains(tag)
            || WiktionaryTags.mergers.contains(tag) || WiktionaryTags.skipped.contains(tag)
            || WiktionaryTags.neutral.contains(tag)
    }

    /// The part of speech a sound's tags limit it to, as Wiktionary names it (D-142).
    ///
    /// - Parameter sound: The sound.
    /// - Returns: The part of speech, or nil when the sound is for every one.
    private static func limitedPartOfSpeech(of sound: WiktionarySound) -> String? {
        sound.tags.lazy.compactMap { WiktionaryTags.partOfSpeechTags[$0] }.first
    }
}
