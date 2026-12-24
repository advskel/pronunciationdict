import PronounceKit

/// The values of the review's lists `order`, `say`, `looks`, and `sounds` (`05` §4.2, D-433, D-447,
/// D-454).
extension PipelineConstants {
    /// P-REV-7: the most meanings a line of `order` lists, the first ones in today's order.
    internal static let reviewMeanings = 20

    /// P-REV-8: the popularity from which a spelling with one meaning is asked about first.
    internal static let reviewPopularFrom = 75

    /// P-REV-12: the longest explainer of a word's use, in characters.
    internal static let longestExplainer = 30

    /// REQ-REV-6: the most meanings an answer puts in order.
    internal static let mostOrdered = 3

    /// REQ-REV-6: the most meanings an answer adds.
    internal static let mostAdded = 2

    /// REQ-REV-5: the hexadecimal digits of a fingerprint.
    internal static let fingerprintDigits = 12

    /// REQ-REV-10: the hexadecimal digits that name a proposed change.
    internal static let lookDigits = 16

    /// REQ-REV-13: the most definitions a line gives for one part of speech.
    internal static let definitionsShown = 3

    /// REQ-REV-13: the longest definition a line gives, in characters; a longer one is cut.
    internal static let longestDefinition = 90

    /// REQ-REV-11: the most hidden lines of one sort that `build` writes for a list.
    internal static let hiddenPool = 300

    /// P-REV-13: the fewest letters of a spelling that the first letters of a description's words
    /// make an acronym (REQ-REV-12).
    internal static let shortestAcronym = 3

    /// REQ-REV-11: the fewest source families, the AI answers left out, that settle a sound.
    internal static let settlingFamilies = 3

    /// REQ-REV-11: the lowest word-frequency rank of an everyday word, which comes before a rare
    /// name.
    internal static let everydayRank = 3_000

    /// REQ-REV-11: the rank in the Census lists from which a name is rare.
    internal static let rareNameRank = 10_000

    /// REQ-REV-11: the population from which a US place comes before its small namesakes.
    internal static let largePlace = 200_000

    /// REQ-REV-11: how many times larger than each namesake such a place is.
    internal static let largePlaceShare = 20

    /// REQ-REV-11: the kinds that a well-known entry of each kind is surely not.
    internal static let plantedKinds: [EntryKind: [EntryKind]] = [
        .place: [.medicine, .language], .organization: [.medicine], .language: [.medicine],
        .medicine: [.place, .language], .title: [.medicine], .person: [.medicine, .place],
        .brand: [.place], .word: [.language],
    ]

    /// REQ-REV-11: how many words after a word, in the alphabet, may lend it a sound to plant.
    internal static let plantedWithin = 20

    /// REQ-REV-15: the lists whose authors checked each pronunciation by hand, so that one is not
    /// asked about only because a reviewer's own is far from it.
    internal static let handChecked: Set<SourceCode> = [misakiGold]

    /// REQ-REV-7, REQ-REV-15: the family whose pronunciation of a name is as likely wrong as right,
    /// so that one that no other source gives is asked about whatever a reviewer's own is.
    internal static let guessingFamily = cmuFamily

    /// REQ-REV-15, D-466: how a vowel is read where the stress of a phrase does not count, as
    /// REQ-MRG-2 reads it without the primary stress.
    internal static let unstressed = ["ɪ": "ə", "ɝ": "ɚ"]

    /// REQ-REV-14: the pronunciations a reviewer doubts or is far from, for the owner.
    internal static let doubtfulPath = "data/out/doubtful.tsv"
}
