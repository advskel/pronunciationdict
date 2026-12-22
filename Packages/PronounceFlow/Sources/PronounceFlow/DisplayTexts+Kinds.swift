import Foundation
import PronounceKit

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// The kinds in words (P-ENT-1, D-130, D-394).
extension DisplayTexts {
    /// The name of each part of speech and verb form a sense can have (P-ENT-3, REQ-UI-10).
    private static let partNames: [PronunciationTag: LocalizedStringResource] = [
        .noun: LocalizedStringResource("noun", comment: "D-430: a tag's part of speech"),
        .verb: LocalizedStringResource("verb", comment: "D-430: a tag's part of speech"),
        .adjective: LocalizedStringResource("adjective", comment: "D-430: a tag's part of speech"),
        .adverb: LocalizedStringResource("adverb", comment: "D-430: a tag's part of speech"),
        .past: LocalizedStringResource("past tense", comment: "D-430: a tag's part of speech"),
        .pastParticiple: LocalizedStringResource(
            "past participle", comment: "D-430: a tag's part of speech"),
        .present: LocalizedStringResource(
            "present tense", comment: "D-430: a tag's part of speech"),
        .determiner: LocalizedStringResource(
            "determiner", comment: "D-430: a tag's part of speech"),
        .pronoun: LocalizedStringResource("pronoun", comment: "D-430: a tag's part of speech"),
        .preposition: LocalizedStringResource(
            "preposition", comment: "D-430: a tag's part of speech"),
        .interjection: LocalizedStringResource(
            "interjection", comment: "D-430: a tag's part of speech"),
        .conjunction: LocalizedStringResource(
            "conjunction", comment: "D-430: a tag's part of speech"),
        .numeral: LocalizedStringResource("numeral", comment: "D-430: a tag's part of speech"),
    ]

    /// The name of each kind.
    private static let kindNames: [EntryKind: LocalizedStringResource] = [
        .word: LocalizedStringResource("Word", comment: "D-130: the kind word"),
        .name: LocalizedStringResource("Name", comment: "D-130: the kind name"),
        .place: LocalizedStringResource("Place", comment: "D-130: the kind place"),
        .person: LocalizedStringResource("Person", comment: "D-130: the kind person"),
        .brand: LocalizedStringResource("Brand", comment: "D-394: the kind brand"),
        .organization: LocalizedStringResource(
            "Organization", comment: "D-130: the kind organization"),
        .fiction: LocalizedStringResource("Fiction", comment: "D-394: the kind fiction"),
        .myth: LocalizedStringResource("Myth & religion", comment: "D-394: the kind myth"),
        .title: LocalizedStringResource(
            "Title", comment: "D-394: the kind title, a film, a show, a book, or a game"),
        .medicine: LocalizedStringResource("Medicine", comment: "D-394: the kind medicine"),
        .science: LocalizedStringResource("Science", comment: "D-394: the kind science"),
        .language: LocalizedStringResource(
            "Language or people", comment: "D-394: the kind language, a language or a people"),
        .topic: LocalizedStringResource("Topic", comment: "D-130: the kind topic"),
    ]

    /// The name of a kind.
    ///
    /// - Parameter kind: The kind.
    /// - Returns: Its name.
    public static func kindName(of kind: EntryKind) -> String {
        kindNames[kind].map { String(localized: $0) } ?? kind.code
    }

    /// A sense in words (REQ-UI-10, D-430).
    ///
    /// - Parameter sense: The parts of speech.
    /// - Returns: Their names, such as "verb, past tense".
    internal static func senseText(of sense: [PronunciationTag]) -> String {
        let names = sense.map { tag in partNames[tag].map { String(localized: $0) } ?? tag.code }
        return names.dropFirst().reduce(names.first ?? "") { line, name in
            String(localized: commaJoin(line, name))
        }
    }
}
