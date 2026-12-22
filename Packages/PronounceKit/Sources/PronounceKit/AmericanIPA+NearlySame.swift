/// Whether two pronunciations are one way of saying a word, written with other weak vowels
/// (REQ-CAT-5, REQ-UI-9, D-415, D-428).
extension AmericanIPA {
    /// Stands for a vowel without the primary stress in `stressedSkeleton`, whichever it is.
    private static let weakVowel = ""

    /// What two pronunciations that are nearly the same share: every consonant but those that
    /// speakers add without noticing, and the vowels with primary stress.
    ///
    /// ɔ is read as ɑ where no ɹ follows it, which many Americans say alike; ɚ and ɝ without
    /// primary stress are an ɹ; and a j after another consonant is left out, as in ˈdui and
    /// ˈdjui. So are a j or w that only joins two vowels (`onsetWithoutLink(at:)`), and the stop
    /// between a nasal and a voiceless fricative, as in ˈmɛmfɪs and ˈmɛmpfəs. The vowel of a lone
    /// syllable counts as stressed.
    private var stressedSkeleton: [String] {
        let sounds = words.joined().enumerated().flatMap { index, syllable -> [String] in
            let onset = onsetWithoutLink(at: index)
            guard syllable.stress == .primary || isOneSyllable else {
                let isRhotic = syllable.nucleus.contains { phoneme in
                    [IPASymbols.rhotic, IPASymbols.rColoredSchwa, IPASymbols.rColoredVowel]
                        .contains(phoneme)
                }
                return onset + [Self.weakVowel] + (isRhotic ? [IPASymbols.rhotic] : [])
                    + syllable.coda
            }
            let nucleus =
                syllable.nucleus == [IPASymbols.openMidBackVowel]
                ? [IPASymbols.openBackVowel] : syllable.nucleus
            return onset + nucleus + syllable.coda
        }
        return sounds.indices.filter { index in
            let before = index > 0 ? sounds[index - 1] : Self.weakVowel
            let isAfterVowel = before == Self.weakVowel || IPASymbols.isVowel(before)
            let isAdded =
                IPASymbols.stopAfterNasal[before] == sounds[index] && index + 1 < sounds.count
                && IPASymbols.voicelessFricatives.contains(sounds[index + 1])
            return sounds[index] != Self.weakVowel && !isAdded
                && (sounds[index] != IPASymbols.palatalGlide || isAfterVowel)
        }
        .map { sounds[$0] }
    }

    /// The consonants that open a syllable, without a j or w that only joins its vowel to the one
    /// before: the j of həˈwaɪji, after aɪ, and the w of ˈnuwɚk, after u.
    ///
    /// - Parameter index: The syllable's place among all of the pronunciation's.
    /// - Returns: The consonants.
    private func onsetWithoutLink(at index: Int) -> [String] {
        let syllables = Array(words.joined())
        let onset = syllables[index].onset
        guard index > 0, syllables[index - 1].coda.isEmpty,
            let vowel = syllables[index - 1].nucleus.last?.last
        else {
            return onset
        }
        return onset == IPASymbols.linkingGlide[vowel].map { [$0] } ? [] : onset
    }

    /// Whether this pronunciation is nearly the same as another: the same but for secondary
    /// stress, the vowels without the primary stress, and sounds added between others
    /// (REQ-CAT-5, REQ-UI-9, D-415, D-428).
    ///
    /// ˈpʌndɪt and ˈpʌndət are, and so are ˈnuɚk and ˈnuwɚk. ˈlɛdɪŋ and ˈlidɪŋ are
    /// not, nor are kəˈlɛkt and ˈkɑlɛkt, which are other words, or other uses of one.
    ///
    /// - Parameter other: Another pronunciation.
    /// - Returns: True when the two are nearly the same.
    public func isNearlySame(as other: Self) -> Bool {
        isSameSound(as: other) || stressedSkeleton == other.stressedSkeleton
    }

    /// Whether this pronunciation is nearly the same as another, syllable by syllable, so that the
    /// two can stand on one card without saying whose each is (REQ-UI-9, D-428).
    ///
    /// They have as many syllables, and a vowel without the primary stress is the other's or
    /// both are single vowels: *Raleigh* ˈɹɑli and ˈɹɔli, *Zapata* zəˈpɑtə and zɑˈpɑtə. *ally*
    /// ˈælaɪ and the name ˈæli are not, nor *core* kɔɹ and the name ˈkɔɹi.
    ///
    /// - Parameter other: Another pronunciation.
    /// - Returns: True when it is.
    public func isNearlySameBySyllable(as other: Self) -> Bool {
        let (own, others) = (Array(words.joined()), Array(other.words.joined()))
        guard own.count == others.count, isNearlySame(as: other) else {
            return false
        }
        return zip(own, others).allSatisfy { first, second in
            let isStressed = first.stress == .primary || own.count == 1
            let pair = [first.nucleus, second.nucleus]
            return isStressed || pair[0] == pair[1]
                || pair.joined().allSatisfy { !IPASymbols.twoLetterPhonemes.contains($0) }
        }
    }
}
