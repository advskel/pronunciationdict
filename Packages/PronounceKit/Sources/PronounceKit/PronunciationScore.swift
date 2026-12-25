/// How an answer's pronunciation scores against the accepted pronunciations of an evaluation
/// item (REQ-EVAL-3, D-290, D-292).
///
/// The three scores nest: an exact answer is close, and a close answer has the primary stress
/// on the right syllable. Both sides are compared in General American form, so a `local` or
/// `self` vowel kept before ɹ (REQ-IPA-10) counts as General American writes it (D-292).
public struct PronunciationScore: Sendable, Hashable {
    /// The sounds of one pronunciation as REQ-MRG-2's comparison reads them, with the places of
    /// its primary stresses.
    private struct Sounds {
        /// The phonemes in order across the words, each ɪ without primary stress read as ə.
        let phonemes: [String]

        /// The index in `phonemes` of the first phoneme of each nucleus with primary stress; the
        /// nucleus of a lone syllable counts (D-290).
        let primaries: Set<Int>

        /// Reads a pronunciation.
        ///
        /// - Parameter ipa: The pronunciation.
        init(_ ipa: AmericanIPA) {
            let general = (try? AmericanIPA(ipa.text, form: .generalAmerican)) ?? ipa
            let syllables = Array(general.words.joined())
            let isLone = general.isOneSyllable
            var readPhonemes: [String] = []
            var stressPlaces: Set<Int> = []
            for syllable in syllables {
                let isStressed = syllable.stress == .primary
                if isStressed || isLone {
                    stressPlaces.insert(readPhonemes.count + syllable.onset.count)
                }
                // REQ-MRG-2, D-112: an ɪ without primary stress reads as ə.
                readPhonemes += syllable.phonemes.map { phoneme in
                    !isStressed && phoneme == IPASymbols.reducibleVowel
                        ? IPASymbols.schwa : phoneme
                }
            }
            self.phonemes = readPhonemes
            self.primaries = stressPlaces
        }
    }

    /// Whether the answer is the same as an accepted pronunciation (REQ-MRG-2).
    public let isExact: Bool

    /// Whether the answer has the primary stress on the right syllable (D-290).
    public let hasRightStress: Bool

    /// Whether the answer is close: at most P-EVAL-3's edits, with the stress right (D-290).
    public let isClose: Bool

    /// How far the answer is from the nearest accepted pronunciation (REQ-REV-14, REQ-EVAL-7).
    public let distance: SoundDistance

    /// Scores an answer.
    ///
    /// Each score holds when it holds against some accepted pronunciation; close and its stress
    /// against the same one.
    ///
    /// - Parameters:
    ///   - answer: The answer's pronunciation.
    ///   - accepted: The accepted pronunciations.
    public init(answer: AmericanIPA, accepted: [AmericanIPA]) {
        let general = { (ipa: AmericanIPA) in
            (try? AmericanIPA(ipa.text, form: .generalAmerican)) ?? ipa
        }
        let answerSounds = Sounds(answer)
        var exact = false
        var stress = false
        var close = false
        var nearest = SoundDistance.far
        for item in accepted {
            let itemSounds = Sounds(item)
            let edits = Self.edits(between: answerSounds.phonemes, and: itemSounds.phonemes)
            let stressed = Self.stressMatches(answerSounds, itemSounds, distance: edits)
            let isSame = general(answer).isSameSound(as: general(item))
            let isNear = stressed && edits <= KitConstants.closeEdits
            exact = exact || isSame
            stress = stress || stressed
            close = close || isNear
            nearest = min(
                nearest, SoundDistance(isSame: isSame, isClose: isNear, edits: edits))
        }
        isExact = exact
        hasRightStress = stress || exact
        isClose = close || exact
        distance = nearest
    }

    /// The fewest insertions, deletions, and substitutions that turn one list into another.
    ///
    /// - Parameters:
    ///   - first: One list.
    ///   - second: The other.
    /// - Returns: The number of edits.
    internal static func edits(between first: [String], and second: [String]) -> Int {
        alignmentCost(first, second, kept: [], among: [])
    }

    /// Whether, in some alignment with the fewest edits, the primary stresses of one side are
    /// all lined up with primary stresses of the other (D-290).
    ///
    /// - Parameters:
    ///   - first: One side.
    ///   - second: The other.
    ///   - distance: The fewest edits between them.
    /// - Returns: True when the stress is on the right syllable.
    private static func stressMatches(_ first: Sounds, _ second: Sounds, distance: Int) -> Bool {
        alignmentCost(
            first.phonemes, second.phonemes, kept: first.primaries, among: second.primaries)
            == distance
            || alignmentCost(
                second.phonemes, first.phonemes, kept: second.primaries, among: first.primaries)
                == distance
    }

    /// The fewest edits between two lists when each index of `kept` in the first must line up
    /// with an index of `among` in the second; a number above any real cost when none can.
    ///
    /// - Parameters:
    ///   - first: One list.
    ///   - second: The other.
    ///   - kept: Indices of the first that may be neither deleted nor lined up elsewhere.
    ///   - among: Indices of the second they may line up with.
    /// - Returns: The cost.
    private static func alignmentCost(
        _ first: [String], _ second: [String], kept: Set<Int>, among: Set<Int>
    ) -> Int {
        let impossible = first.count + second.count + 1
        var previous = Array(0...second.count)
        for index in first.indices {
            var current = Array(repeating: impossible, count: second.count + 1)
            current[0] = kept.contains(index) ? impossible : min(impossible, previous[0] + 1)
            for other in second.indices {
                var best = current[other] + 1
                if !kept.contains(index) {
                    best = min(best, previous[other + 1] + 1)
                }
                if !kept.contains(index) || among.contains(other) {
                    let step = first[index] == second[other] ? 0 : 1
                    best = min(best, previous[other] + step)
                }
                current[other + 1] = min(best, impossible)
            }
            previous = current
        }
        return previous[second.count]
    }
}
