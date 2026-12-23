import Foundation
import PronounceKit

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// The kinds and the parts of speech in words, as a card shows them and as VoiceOver says them
/// (P-ENT-1, D-130, D-394, D-440).
extension DisplayTexts {
    /// The name of each part of speech and verb form a sense can have (P-ENT-3, REQ-UI-10).
    private static let partNames: [PronunciationTag: LocalizedStringResource] = [
        .noun: LocalizedStringResource("noun", comment: "D-430: a part of speech"),
        .verb: LocalizedStringResource("verb", comment: "D-430: a part of speech"),
        .adjective: LocalizedStringResource("adjective", comment: "D-430: a part of speech"),
        .adverb: LocalizedStringResource("adverb", comment: "D-430: a part of speech"),
        .past: LocalizedStringResource("past tense", comment: "D-430: a part of speech"),
        .pastParticiple: LocalizedStringResource(
            "past participle", comment: "D-430: a part of speech"),
        .present: LocalizedStringResource(
            "present tense", comment: "D-430: a part of speech"),
        .determiner: LocalizedStringResource(
            "determiner", comment: "D-430: a part of speech"),
        .pronoun: LocalizedStringResource("pronoun", comment: "D-430: a part of speech"),
        .preposition: LocalizedStringResource(
            "preposition", comment: "D-430: a part of speech"),
        .interjection: LocalizedStringResource(
            "interjection", comment: "D-430: a part of speech"),
        .conjunction: LocalizedStringResource(
            "conjunction", comment: "D-430: a part of speech"),
        .numeral: LocalizedStringResource("numeral", comment: "D-430: a part of speech"),
    ]

    /// The forms of a verb, each of which says by itself that the word is one.
    private static let verbForms: Set<PronunciationTag> = [.past, .pastParticiple, .present]

    /// The name of each kind, as short as it is clear: a slash stands for "or" (D-440).
    private static let kindNames: [EntryKind: LocalizedStringResource] = [
        .word: LocalizedStringResource("Word", comment: "D-130: the kind word"),
        .name: LocalizedStringResource("Name", comment: "D-130: the kind name"),
        .place: LocalizedStringResource("Place", comment: "D-130: the kind place"),
        .person: LocalizedStringResource("Person", comment: "D-130: the kind person"),
        .brand: LocalizedStringResource("Brand", comment: "D-394: the kind brand"),
        .organization: LocalizedStringResource(
            "Organization", comment: "D-130: the kind organization"),
        .fiction: LocalizedStringResource("Fiction", comment: "D-394: the kind fiction"),
        .myth: LocalizedStringResource("Myth / Religion", comment: "D-440: the kind myth"),
        .title: LocalizedStringResource(
            "Title", comment: "D-394: the kind title, a film, a show, a book, or a game"),
        .medicine: LocalizedStringResource("Medicine", comment: "D-394: the kind medicine"),
        .science: LocalizedStringResource("Science", comment: "D-394: the kind science"),
        .language: LocalizedStringResource(
            "Language / People", comment: "D-440: the kind language, a language or a people"),
        .topic: LocalizedStringResource("Topic", comment: "D-130: the kind topic"),
    ]

    /// What VoiceOver says for a kind whose name has a slash (REQ-A11Y-1, D-440).
    private static let spokenKindNames: [EntryKind: LocalizedStringResource] = [
        .myth: LocalizedStringResource(
            "Myth or religion", comment: "D-440: VoiceOver's reading of the kind myth"),
        .language: LocalizedStringResource(
            "Language or people", comment: "D-440: VoiceOver's reading of the kind language"),
    ]

    /// The name of a kind.
    ///
    /// - Parameter kind: The kind.
    /// - Returns: Its name.
    public static func kindName(of kind: EntryKind) -> String {
        kindNames[kind].map { String(localized: $0) } ?? kind.code
    }

    /// What VoiceOver says for a kind (REQ-A11Y-1, D-440).
    ///
    /// - Parameter kind: The kind.
    /// - Returns: Its name, without a slash.
    internal static func spokenKindName(of kind: EntryKind) -> String {
        spokenKindNames[kind].map { String(localized: $0) } ?? kindName(of: kind)
    }

    /// The senses of a word's uses in words, each part of speech once: what stands beside a split
    /// word's tag, for one (REQ-UI-10, REQ-UI-11, D-430, D-440).
    ///
    /// - Parameter senses: The parts of speech of each use.
    /// - Returns: Their names, such as "noun, adjective"; empty for none.
    internal static func senseText(of senses: [[PronunciationTag]]) -> String {
        var names: [String] = []
        for name in senses.flatMap({ partsOfSpeech(of: $0) }) where !names.contains(name) {
            names.append(name)
        }
        return joinedByCommas(names)
    }

    /// The names of one use's parts of speech, "verb" left out beside a form of a verb: the past
    /// tense *read* is "past tense".
    ///
    /// - Parameter sense: The parts of speech.
    /// - Returns: Their names, in the sense's order.
    private static func partsOfSpeech(of sense: [PronunciationTag]) -> [String] {
        let hasForm = !verbForms.isDisjoint(with: sense)
        return sense.filter { $0 != .verb || !hasForm }.map { tag in
            partNames[tag].map { String(localized: $0) } ?? tag.code
        }
    }
}
