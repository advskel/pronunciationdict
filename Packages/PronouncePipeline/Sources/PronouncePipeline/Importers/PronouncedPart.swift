import PronounceKit

/// Finds the part of a name that a source pronounces (REQ-IMP-4, D-165).
///
/// The candidates are the whole name, each word of it, and each part of a word with hyphens or
/// dashes. A candidate fits a pronunciation when its search key begins with letters that table 3.1
/// allows for the first sound, and its vowel-letter groups are within one of the syllables.
internal enum PronouncedPart {
    /// The characters that split a word into parts (P-KEY-5's hyphens).
    private static let hyphens: Set<Character> = [
        "-", "\u{2010}", "\u{2011}", "\u{2012}", "\u{2013}", "\u{2014}", "\u{2015}", "\u{2212}",
    ]

    /// The part pronounced, trying the names from the nearest back.
    ///
    /// - Parameters:
    ///   - names: The names given before the pronunciation, nearest first.
    ///   - readings: The pronunciation's readings; a candidate fits when it fits one of them.
    /// - Returns: The part, or nil when nothing fits.
    internal static func part(of names: [String], readings: [AmericanIPA]) -> String? {
        for name in names {
            if let part = part(of: name, readings: readings) {
                return part
            }
        }
        return nil
    }

    /// The part of one name pronounced.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - readings: The pronunciation's readings.
    /// - Returns: The whole name when it fits; otherwise the last word that fits a one-word
    ///   pronunciation, or the words that fit a several-word one in order; nil when nothing fits.
    internal static func part(of name: String, readings: [AmericanIPA]) -> String? {
        let words = name.split(whereSeparator: \.isWhitespace).map(String.init)
        var candidates: [String] = []
        for word in words {
            candidates.append(word)
            let parts = word.split(whereSeparator: hyphens.contains).map(String.init)
            if parts.count > 1 {
                candidates += parts
            }
        }
        for reading in readings {
            let phonemes = reading.phonemesByWord
            let syllables = reading.syllableCounts
            guard let first = phonemes.first?.first else {
                continue
            }
            if fits(name, firstSound: first, syllables: syllables.reduce(0, +)) {
                return name
            }
            if phonemes.count == 1 {
                if let word = candidates.last(where: { candidate in
                    fits(candidate, firstSound: first, syllables: syllables[0])
                }) {
                    return word
                }
                continue
            }
            // D-165: a pronunciation of several words takes as many words, chosen from the last.
            var chosen: [String] = []
            var limit = candidates.count
            for (wordPhonemes, count) in zip(phonemes, syllables).reversed() {
                guard let sound = wordPhonemes.first,
                    let index = (0..<limit).last(where: { candidate in
                        fits(candidates[candidate], firstSound: sound, syllables: count)
                    })
                else {
                    chosen = []
                    break
                }
                chosen.insert(candidates[index], at: 0)
                limit = index
            }
            if chosen.count == phonemes.count {
                return chosen.joined(separator: " ")
            }
        }
        return nil
    }

    /// Whether a candidate fits a first sound and a syllable count (REQ-IMP-4).
    ///
    /// - Parameters:
    ///   - candidate: The candidate.
    ///   - firstSound: The pronunciation's first phoneme.
    ///   - syllables: Its syllables.
    /// - Returns: True when its letters can begin the sound and its vowel groups are close.
    internal static func fits(_ candidate: String, firstSound: String, syllables: Int) -> Bool {
        let letters = SpellingKeys.searchKey(candidate).filter(\.isLetter)
        guard canBegin(letters, firstSound: firstSound) else {
            return false
        }
        return abs(vowelGroups(letters) - syllables) <= PipelineConstants.vowelGroupTolerance
    }

    /// Whether letters can begin a sound, by table 3.1 (D-165).
    ///
    /// - Parameters:
    ///   - letters: The candidate's folded letters.
    ///   - firstSound: The sound.
    /// - Returns: True when they begin with one of the sound's entries, or, for a vowel, with h
    ///   before one.
    internal static func canBegin(_ letters: String, firstSound: String) -> Bool {
        let entries = PipelineConstants.firstLetters[firstSound] ?? []
        if entries.contains(where: letters.hasPrefix) {
            return true
        }
        guard AmericanIPA.isVowel(firstSound) else {
            return false
        }
        let silent = PipelineConstants.silentLetterBeforeVowel
        return letters.hasPrefix(silent)
            && entries.contains { letters.dropFirst(silent.count).hasPrefix($0) }
    }

    /// The number of runs of vowel letters (a, e, i, o, u, y) in folded letters.
    ///
    /// - Parameter letters: The letters.
    /// - Returns: The count of runs.
    internal static func vowelGroups(_ letters: String) -> Int {
        var groups = 0
        var isInGroup = false
        for letter in letters {
            let isVowel = PipelineConstants.vowelLetters.contains(letter)
            if isVowel, !isInGroup {
                groups += 1
            }
            isInGroup = isVowel
        }
        return groups
    }
}
