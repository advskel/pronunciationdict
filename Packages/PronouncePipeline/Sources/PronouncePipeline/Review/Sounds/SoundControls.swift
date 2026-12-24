import PronounceKit

/// Makes the hidden lines of the review's list `sounds` (REQ-REV-11, REQ-REV-15).
internal struct SoundControls {
    /// A word with a sound that several source families settle.
    private struct SettledWord {
        /// The word.
        let spelling: String

        /// Its first sound.
        let sound: AmericanIPA
    }

    /// The settled words in the order of the alphabet: a source's slip gives a word the sound of
    /// one near it, and so does a planted one.
    private let words: [SettledWord]

    /// The place of each settled word among them.
    private let places: [ExactText: Int]

    /// Finds the settled words.
    ///
    /// - Parameter entries: Every entry.
    internal init(entries: [Entry]) {
        let settled = entries.compactMap { entry -> SettledWord? in
            guard entry.kind == .word, entry.isPlain, entry.sense.isEmpty,
                let first = entry.pronunciations.first(where: \.language.isAmericanEnglish),
                first.isSettled, let sound = first.americanIPA
            else {
                return nil
            }
            return SettledWord(spelling: entry.spelling, sound: sound)
        }
        words = settled.sorted { $0.spelling.precedesInCodePoints($1.spelling) }
        let numbered = words.enumerated().map { (ExactText($1.spelling), $0) }
        places = Dictionary(numbered) { first, _ in first }
    }

    /// The hidden line of a spelling with one meaning whose every sound several source families
    /// give: two that are both right, or one beside the sound of a word near it.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The line, or nil when the spelling gives none.
    internal func line(for spelling: ReviewSpelling) -> SoundLine? {
        guard spelling.cards.shown.count == 1, let meaning = spelling.question.meanings.first
        else {
            return nil
        }
        let own = spelling.group.entries[spelling.cards.shown[0]].pronunciations
            .filter(\.language.isAmericanEnglish)
        let sounds = spelling.cards.sounds
        guard own.allSatisfy(\.isSettled), sounds.count <= 1 + 1 else {
            return nil
        }
        let planted = sounds.count == 1 ? slip(near: spelling.question.spelling) : nil
        guard sounds.count > 1 || planted != nil else {
            return nil
        }
        return SoundLine(
            question: SoundQuestion(
                spelling: spelling.question.spelling,
                about: meaning.text(isMarked: true),
                sounds: sounds + [planted].compactMap(\.self),
                guided: [],
                doubted: planted ?? sounds[0],
                proposed: nil,
                popularity: spelling.question.popularity,
                basis: spelling.question.fingerprint
            ),
            expected: sounds
        )
    }

    /// The sound of the next settled word in the alphabet that is far from a word's own.
    ///
    /// - Parameter spelling: The word.
    /// - Returns: The sound, or nil when the word is not settled, or none near it is far enough.
    private func slip(near spelling: String) -> String? {
        guard let place = places[ExactText(spelling)] else {
            return nil
        }
        return words[(place + 1)...].prefix(PipelineConstants.plantedWithin)
            .first { other in
                PronunciationScore(answer: other.sound, accepted: [words[place].sound]).distance
                    == .far
            }?
            .sound.text
    }
}
