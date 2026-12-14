import Foundation
import PronounceFlow
import PronounceKit

/// Every text the screens show, each in the String Catalog (REQ-UI-4).
///
/// The texts of labels come from P-ENT-2 and the others from D-130. Text from the dictionary is
/// only ever placed into these as plain text, never read as Markdown (REQ-SEC-4).
internal enum DisplayTexts {
    /// D-130: what joins source names.
    internal static let sourceSeparator = ", "

    /// D-130: the search field's placeholder (REQ-UI-5).
    internal static let placeholder = LocalizedStringResource(
        "Word or name", comment: "D-130: the search field's placeholder")

    /// D-130: the one-line hint of an empty field.
    internal static let hint = LocalizedStringResource(
        "Type a word or a name, then tap Search.", comment: "D-130: the hint of an empty field")

    /// `06` §4: the result when nothing matches.
    internal static let nothingFound = LocalizedStringResource(
        "No pronunciation found", comment: "06 section 4: nothing matched")

    /// D-130: the warning on an AI answer or an on-phone guess (REQ-UI-12).
    internal static let mayBeWrong = LocalizedStringResource(
        "May be wrong", comment: "D-130: the warning on an AI answer or a guess")

    /// REQ-UI-12: the mark on a pronunciation from the override list.
    internal static let checked = LocalizedStringResource(
        "Checked", comment: "REQ-UI-12: the mark on a hand-checked pronunciation")

    /// The message of a dictionary problem (REQ-DB-3, D-130).
    ///
    /// - Parameter problem: The problem.
    /// - Returns: Its message.
    internal static func message(for problem: DictionaryProblem) -> LocalizedStringResource {
        switch problem {
        case .missingOrDamaged:
            LocalizedStringResource(
                "The dictionary is missing or damaged. Reinstall the app.",
                comment: "D-130: the dictionary is missing or unreadable")

        case .tooNew:
            LocalizedStringResource(
                "This dictionary is too new for this version of the app. Update the app.",
                comment: "D-130: the dictionary's schema is newer than the app's")
        }
    }

    /// The text of a pronunciation's label (P-ENT-2); an original-language one names its
    /// language (D-129).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The label's text.
    internal static func label(of pronunciation: CardPronunciation) -> String {
        if let language = pronunciation.languageName {
            return String(
                localized: "\(language) (original)",
                comment: "P-ENT-2: the label original, after the language's name")
        }
        return String(localized: labelText(pronunciation.label))
    }

    /// The text of a label other than `original` (P-ENT-2).
    ///
    /// - Parameter label: The label.
    /// - Returns: Its text.
    private static func labelText(_ label: PronunciationLabel) -> LocalizedStringResource {
        switch label {
        case .common:
            LocalizedStringResource("Common US", comment: "P-ENT-2: the label common")

        case .also:
            LocalizedStringResource("Also heard", comment: "P-ENT-2: the label also")

        case .local:
            LocalizedStringResource("Local", comment: "P-ENT-2: the label local")

        case .own:
            LocalizedStringResource("Own pronunciation", comment: "P-ENT-2: the label self")

        case .american:
            LocalizedStringResource("American English", comment: "P-ENT-2: the label american")

        case .original:
            LocalizedStringResource("Original", comment: "P-ENT-2: original, language unknown")

        case .derived:
            LocalizedStringResource("From its parts", comment: "P-ENT-2: the label derived")

        case .aiAnswer:
            LocalizedStringResource("AI answer", comment: "P-ENT-2: the label ai")

        case .guess:
            LocalizedStringResource("On-phone guess", comment: "P-ENT-2: the label guess")
        }
    }

    /// The line under a card's spelling: its kinds, then its context if it has one
    /// (REQ-UI-10, D-125, D-130).
    ///
    /// - Parameter card: The card.
    /// - Returns: The line, such as "Place · Peabody, Massachusetts".
    internal static func kindLine(of card: EntryCard) -> String {
        let parts =
            card.kinds.map { String(localized: kindText($0)) }
            + (card.context.isEmpty ? [] : [card.context])
        return parts.dropFirst().reduce(parts.first ?? "") { line, part in
            String(localized: "\(line) · \(part)", comment: "REQ-UI-10: between kind and context")
        }
    }

    /// The name of a kind (D-130).
    ///
    /// - Parameter kind: The kind.
    /// - Returns: Its name.
    private static func kindText(_ kind: EntryKind) -> LocalizedStringResource {
        switch kind {
        case .word:
            LocalizedStringResource("Word", comment: "D-130: the kind word")

        case .name:
            LocalizedStringResource("Name", comment: "D-130: the kind name")

        case .place:
            LocalizedStringResource("Place", comment: "D-130: the kind place")

        case .person:
            LocalizedStringResource("Person", comment: "D-130: the kind person")

        case .organization:
            LocalizedStringResource("Organization", comment: "D-130: the kind organization")

        case .topic:
            LocalizedStringResource("Topic", comment: "D-130: the kind topic")
        }
    }

    /// A pronunciation's IPA between slashes (REQ-UI-11).
    ///
    /// - Parameter ipa: The IPA.
    /// - Returns: The IPA between slashes.
    internal static func slashed(_ ipa: String) -> String {
        String(localized: "/\(ipa)/", comment: "REQ-UI-11: IPA between slashes")
    }
}
