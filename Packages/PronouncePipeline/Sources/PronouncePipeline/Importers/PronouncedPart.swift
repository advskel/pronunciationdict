import PronounceKit

/// Finds the part of a name that a source pronounces (REQ-IMP-4, D-165, D-194, D-195, D-202).
///
/// The candidates are the whole name and those of `NameCandidates`. A candidate fits a
/// pronunciation when its search key begins with letters that table 3.1 allows for the first
/// sound, ends with letters that table 3.3 allows for the last sound, and its vowel-letter groups
/// are within one of the syllables.
internal enum PronouncedPart {
    /// The part pronounced, trying the names from the nearest back.
    ///
    /// - Parameters:
    ///   - names: The names given before the pronunciation, nearest first.
    ///   - abbreviation: The abbreviation right before the pronunciation, if any: it is the part
    ///     when nothing else fits, or when it agrees with the sounds better than what does
    ///     (D-416).
    ///   - readings: The pronunciation's readings; a candidate fits when it fits one of them.
    ///   - kind: The kind of the entry, which says which end of a name a pronunciation of one
    ///     word is sought from (D-202).
    /// - Returns: The part, or nil when nothing fits.
    internal static func part(
        of names: [String], abbreviation: String?, readings: [AmericanIPA], kind: EntryKind
    ) -> String? {
        let found = names.lazy
            .compactMap { part(of: $0, surname: nil, readings: readings, kind: kind) }
            .first
        guard let abbreviation, let found else {
            return found ?? abbreviation
        }
        let agreement = { (text: String) -> Double in
            readings.map { reading in
                LetterAgreement.share(of: text, with: reading.phonemesByWord.flatMap(\.self))
            }
            .max() ?? 0
        }
        let needed = agreement(found) + PipelineConstants.abbreviationAgreement
        return agreement(abbreviation) >= needed ? abbreviation : found
    }

    /// The part of one name pronounced.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - surname: For Say How? and VOA, the surname as the source writes it before its comma;
    ///     when it has several words it is also one candidate, in its place (D-176).
    ///   - readings: The pronunciation's readings.
    ///   - kind: The kind of the entry (D-202).
    /// - Returns: The whole name when it fits and has no more words than the pronunciation;
    ///   otherwise the candidate that fits a one-word pronunciation, or the candidates that fit a
    ///   several-word one in order; nil when nothing fits.
    internal static func part(
        of name: String, surname: String?, readings: [AmericanIPA], kind: EntryKind
    ) -> String? {
        let candidates = NameCandidates(name: name, surname: surname)
        for reading in readings {
            if let part = part(of: candidates, reading: reading, kind: kind) {
                return part
            }
        }
        return nil
    }

    /// Whether a one-word pronunciation of an entry of this kind takes the first candidate that
    /// fits: for a place, an organization, or a topic, the first; for a person or a name, the
    /// last (D-202).
    ///
    /// - Parameter kind: The entry's kind.
    /// - Returns: True when the first candidate wins.
    internal static func takesFirst(_ kind: EntryKind) -> Bool {
        kind != .person && kind != .name
    }

    /// The part one reading of a pronunciation gives.
    ///
    /// - Parameters:
    ///   - name: The name's candidates.
    ///   - reading: The reading.
    ///   - kind: The entry's kind.
    /// - Returns: The part, or nil when nothing fits this reading.
    private static func part(of name: NameCandidates, reading: AmericanIPA, kind: EntryKind)
        -> String?
    {
        let phonemes = reading.phonemesByWord
        let syllables = reading.syllableCounts
        guard let first = phonemes.first?.first, let last = phonemes.last?.last else {
            return nil
        }
        // D-169: the whole name has no more words than the pronunciation.
        if name.wordCount <= phonemes.count,
            fits(
                name.whole,
                firstSound: first,
                lastSound: last,
                syllables: syllables.reduce(0, +),
                joinsParticle: false
            )
        {
            return name.whole
        }
        let fitting = { (candidate: NameCandidate, sounds: [String], count: Int) -> Bool in
            guard let wordFirst = sounds.first, let wordLast = sounds.last else {
                return false
            }
            return fits(
                candidate.text,
                firstSound: wordFirst,
                lastSound: wordLast,
                syllables: count,
                joinsParticle: candidate.joinsParticle
            )
        }
        if phonemes.count == 1 {
            // D-194: a particle never stands alone.
            let found = name.candidates.filter { candidate in
                !candidate.isParticle && fitting(candidate, phonemes[0], syllables[0])
            }
            return clearest(among: found, sounds: phonemes[0], kind: kind)?.text
        }
        // D-165: a pronunciation of several words takes as many candidates, chosen from the last
        // back, none overlapping another (D-195).
        let fitted = zip(phonemes, syllables).map { sounds, count in
            name.candidates.filter { fitting($0, sounds, count) }
                .sorted { lhs, rhs in
                    lhs.end != rhs.end ? lhs.end > rhs.end : lhs.length > rhs.length
                }
        }
        let chosen = choose(fitted, before: nil, in: name)
        return chosen.isEmpty ? nil : name.joined(chosen)
    }

    /// The candidate that a one-word pronunciation takes, of those that fit it.
    ///
    /// - Parameters:
    ///   - found: The candidates that fit.
    ///   - sounds: The pronunciation's phonemes.
    ///   - kind: The entry's kind.
    /// - Returns: The first or the last that fits, by the kind, and at one place the longest
    ///   (D-202, D-194, D-195), unless another agrees with the sounds clearly better: then that
    ///   one (D-408).
    private static func clearest(
        among found: [NameCandidate], sounds: [String], kind: EntryKind
    ) -> NameCandidate? {
        let ordered = found.sorted { lhs, rhs in
            guard takesFirst(kind) else {
                return lhs.end != rhs.end ? lhs.end > rhs.end : lhs.length > rhs.length
            }
            return lhs.start != rhs.start ? lhs.start < rhs.start : lhs.length > rhs.length
        }
        guard let usual = ordered.first else {
            return nil
        }
        let agreement = { LetterAgreement.share(of: $0, with: sounds) }
        var best = (candidate: usual, share: agreement(usual.text))
        let needed = best.share + PipelineConstants.clearlyBetterAgreement
        for candidate in ordered.dropFirst() {
            let share = agreement(candidate.text)
            if share >= needed, share > best.share {
                best = (candidate, share)
            }
        }
        return best.candidate
    }

    /// Chooses a candidate for each word of a pronunciation, from the last word back: for each,
    /// the one that ends latest, and at one place the longest, that leaves the earlier words a
    /// choice too.
    ///
    /// - Parameters:
    ///   - fitted: For each word of the pronunciation still to place, the candidates that fit it,
    ///     best first.
    ///   - next: The candidate chosen for the word after them, if any.
    ///   - name: The name's candidates.
    /// - Returns: The candidates chosen, in order, or none when the words cannot all be placed.
    private static func choose(
        _ fitted: [[NameCandidate]], before next: NameCandidate?, in name: NameCandidates
    ) -> [NameCandidate] {
        guard let options = fitted.last else {
            return []
        }
        for candidate in options where candidate.end < next?.start ?? Int.max {
            // D-194: a particle is taken only with the word after it.
            if candidate.isParticle, !(next.map { name.follows($0, particle: candidate) } ?? false)
            {
                continue
            }
            if fitted.count == 1 {
                return [candidate]
            }
            let earlier = choose(Array(fitted.dropLast()), before: candidate, in: name)
            if !earlier.isEmpty {
                return earlier + [candidate]
            }
        }
        return []
    }

    /// Whether a candidate fits a pronunciation's first and last sounds and its syllable count
    /// (REQ-IMP-4, D-202).
    ///
    /// - Parameters:
    ///   - candidate: The candidate.
    ///   - firstSound: The pronunciation's first phoneme.
    ///   - lastSound: Its last phoneme.
    ///   - syllables: Its syllables.
    ///   - joinsParticle: Whether it begins with a particle joined to the next word, which then
    ///     fits only when that word cannot begin the pronunciation by itself (D-194): *of Omni*
    ///     never fits /ˈɑmnaɪ/, *de Gaulle* fits /dəˈɡoʊl/.
    /// - Returns: True when its letters can begin and end the sounds and its vowel groups are
    ///   close.
    internal static func fits(
        _ candidate: String,
        firstSound: String,
        lastSound: String,
        syllables: Int,
        joinsParticle: Bool
    ) -> Bool {
        let letters = SpellingKeys.searchKey(candidate).filter(\.isLetter)
        guard canBegin(letters, firstSound: firstSound), canEnd(letters, lastSound: lastSound)
        else {
            return false
        }
        // D-194: a joined particle is part of the pronunciation only when its word cannot begin
        // it.
        if joinsParticle,
            let word = candidate.split(whereSeparator: \.isWhitespace).last,
            canBegin(
                SpellingKeys.searchKey(String(word)).filter(\.isLetter), firstSound: firstSound)
        {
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

    /// Whether letters can end a sound, by table 3.3 (D-202).
    ///
    /// A final e is skipped when the letters before it end the sound. Then a final s or t may be
    /// silent after any sound's letters, and a final x, d, z, h, or gh after a vowel's.
    ///
    /// - Parameters:
    ///   - letters: The candidate's folded letters.
    ///   - lastSound: The sound.
    /// - Returns: True when they end with one of the sound's entries, allowing those silent
    ///   letters.
    internal static func canEnd(_ letters: String, lastSound: String) -> Bool {
        let entries = PipelineConstants.lastLetters[lastSound] ?? []
        let silent =
            AmericanIPA.isVowel(lastSound)
            ? PipelineConstants.silentAfterVowel : PipelineConstants.silentAfterAnySound
        let endsSound = { (form: Substring) -> Bool in
            entries.contains { form.hasSuffix($0) }
        }
        let withoutE = { (form: Substring) -> [Substring] in
            form.count > 1 && form.hasSuffix(PipelineConstants.silentFinalE)
                ? [form, form.dropLast(PipelineConstants.silentFinalE.count)] : [form]
        }
        for form in withoutE(Substring(letters)) {
            if endsSound(form) {
                return true
            }
            for ending in silent where form.hasSuffix(ending) {
                if withoutE(form.dropLast(ending.count)).contains(where: endsSound) {
                    return true
                }
            }
        }
        return false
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
