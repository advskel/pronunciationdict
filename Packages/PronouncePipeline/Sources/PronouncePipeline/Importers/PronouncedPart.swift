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
            if let part = part(of: name, surname: nil, readings: readings) {
                return part
            }
        }
        return nil
    }

    /// The part of one name pronounced.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - surname: For Say How? and VOA, the surname as the source writes it before its comma;
    ///     when it has several words it is also one candidate, in its place (D-176).
    ///   - readings: The pronunciation's readings.
    /// - Returns: The whole name when it fits and has no more words than the pronunciation;
    ///   otherwise the last candidate that fits a one-word pronunciation, or the candidates that
    ///   fit a several-word one in order; nil when nothing fits.
    internal static func part(
        of name: String, surname: String?, readings: [AmericanIPA]
    ) -> String? {
        let words = name.split(whereSeparator: \.isWhitespace).map(String.init)
        let candidates = Self.candidates(of: words, surname: surname)
        for reading in readings {
            if let part = part(
                of: name, words: words.count, candidates: candidates, reading: reading)
            {
                return part
            }
        }
        return nil
    }

    /// The candidates of a name, in order, each with the candidate index below which a choice
    /// of it leaves the next choice: its own index, or the joined surname's for a candidate
    /// inside the surname, so that the joined surname is never chosen with one of its own words
    /// (D-176).
    ///
    /// - Parameters:
    ///   - words: The name's words.
    ///   - surname: The surname before the comma, if any.
    /// - Returns: The candidates and their floors.
    private static func candidates(of words: [String], surname: String?) -> [(
        text: String, floor: Int
    )] {
        let surnameWords = surname?.split(whereSeparator: \.isWhitespace).map(String.init) ?? []
        let surnameStart =
            surnameWords.count > 1
            ? words.indices.first { start in words[start...].starts(with: surnameWords) } : nil
        var candidates: [(text: String, floor: Int)] = []
        var joinedIndex: Int?
        for (position, word) in words.enumerated() {
            if position == surnameStart {
                joinedIndex = candidates.count
                candidates.append((surnameWords.joined(separator: " "), candidates.count))
            }
            let isInSurname =
                surnameStart.map { start in
                    (start..<(start + surnameWords.count)).contains(position)
                } ?? false
            let floor = isInSurname ? joinedIndex : nil
            let parts = word.split(whereSeparator: hyphens.contains).map(String.init)
            for text in [word] + (parts.count > 1 ? parts : []) {
                candidates.append((text, floor ?? candidates.count))
            }
        }
        return candidates
    }

    /// The part one reading of a pronunciation gives.
    ///
    /// - Parameters:
    ///   - name: The whole name.
    ///   - words: How many words the name has between spaces.
    ///   - candidates: Its candidates, with their floors.
    ///   - reading: The reading.
    /// - Returns: The part, or nil when nothing fits this reading.
    private static func part(
        of name: String,
        words: Int,
        candidates: [(text: String, floor: Int)],
        reading: AmericanIPA
    ) -> String? {
        let phonemes = reading.phonemesByWord
        let syllables = reading.syllableCounts
        guard let first = phonemes.first?.first else {
            return nil
        }
        // D-169: the whole name has no more words than the pronunciation.
        if words <= phonemes.count, fits(name, firstSound: first, syllables: syllables.reduce(0, +))
        {
            return name
        }
        if phonemes.count == 1 {
            return candidates.last { candidate in
                fits(candidate.text, firstSound: first, syllables: syllables[0])
            }?.text
        }
        // D-165: a pronunciation of several words takes as many words, chosen from the last.
        var chosen: [String] = []
        var limit = candidates.count
        for (wordPhonemes, count) in zip(phonemes, syllables).reversed() {
            guard let sound = wordPhonemes.first,
                let index = (0..<limit).last(where: { candidate in
                    fits(candidates[candidate].text, firstSound: sound, syllables: count)
                })
            else {
                return nil
            }
            chosen.insert(candidates[index].text, at: 0)
            limit = candidates[index].floor
        }
        return chosen.joined(separator: " ")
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
