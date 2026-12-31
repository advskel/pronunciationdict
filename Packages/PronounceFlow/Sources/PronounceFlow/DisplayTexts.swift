import Foundation
import PronounceKit

/// Every text the screens show, each a key of the app's String Catalog (REQ-UI-4).
///
/// The texts of labels come from P-ENT-2 and the others from D-130. Each key is its own English
/// text, so with no catalog, as on the Mac in `swift test`, each text reads as the app shows it;
/// that is why the texts live here, below the screen, where they are tested (D-124, R1-28). Text
/// from the dictionary is only ever placed into these as an argument, never used as a key or read
/// as Markdown (REQ-SEC-4). A text that holds a value is made in `DisplayTexts+Patterns.swift`,
/// where a test reads its key (R3-8).
public enum DisplayTexts {
    /// Bytes in a megabyte, for the Debug line.
    private static let bytesPerMegabyte = 1_000_000.0

    /// Milliseconds in a second.
    private static let millisecondsPerSecond = 1_000.0

    /// Attoseconds in a millisecond.
    private static let attosecondsPerMillisecond = 1e15

    /// Numbers with one decimal place.
    private static let oneDecimal = FloatingPointFormatStyle<Double>.number.precision(
        .fractionLength(1))

    /// D-130: the search field's placeholder (REQ-UI-5).
    public static var placeholder: LocalizedStringResource {
        LocalizedStringResource("Word or name", comment: "D-130: the search field's placeholder")
    }

    /// D-130: the one-line hint of an empty field.
    public static var hint: LocalizedStringResource {
        LocalizedStringResource(
            "Type a word or a name, then tap Search.", comment: "D-130: the hint of an empty field")
    }

    /// `06` §4: the result when nothing matches.
    public static var nothingFound: LocalizedStringResource {
        LocalizedStringResource("No pronunciation found", comment: "06 section 4: nothing matched")
    }

    /// REQ-UI-15: the heading of the "Did you mean" words.
    public static var didYouMean: LocalizedStringResource {
        LocalizedStringResource("Did you mean", comment: "REQ-UI-15: before the offered words")
    }

    /// The message of a dictionary problem (REQ-DB-3, D-130).
    ///
    /// - Parameter problem: The problem.
    /// - Returns: Its message.
    public static func message(for problem: DictionaryProblem) -> LocalizedStringResource {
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

    /// The words of a mark on a pronunciation (REQ-UI-12, D-126, D-431).
    ///
    /// - Parameters:
    ///   - flag: The mark.
    ///   - pronunciation: The pronunciation.
    /// - Returns: The warning, which says what an American English one is, or "Checked".
    public static func text(of flag: PronunciationFlag, on pronunciation: CardPronunciation)
        -> LocalizedStringResource
    {
        switch (flag, pronunciation.label) {
        case (.mayBeWrong, .aiAnswer), (.mayBeWrong, .derived),
            (.mayBeWrong, .derivedMain):
            LocalizedStringResource(
                "AI answer, may be wrong", comment: "D-431: the warning on an AI answer")

        case (.mayBeWrong, .guess):
            LocalizedStringResource(
                "Not in the dictionary. This pronunciation is an AI guess and may be wrong.",
                comment: "D-529: the warning on a guess")

        case (.mayBeWrong, _):
            LocalizedStringResource(
                "May be wrong", comment: "D-130: the warning on an original-language AI answer")

        case (.checked, _):
            LocalizedStringResource(
                "Checked", comment: "REQ-UI-12: the mark on a hand-checked pronunciation")
        }
    }

    /// The text of a pronunciation's label, when it tells something (P-ENT-2, REQ-UI-11, D-431):
    /// whose it is, or the language of an original one (D-129).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The label's text; nil for a label that is not shown.
    public static func label(of pronunciation: CardPronunciation) -> String? {
        switch pronunciation.label {
        case .local:
            String(
                localized: LocalizedStringResource("Local", comment: "P-ENT-2: the label local"))

        case .own:
            String(
                localized: LocalizedStringResource(
                    "Own pronunciation", comment: "P-ENT-2: the label self"))

        case .original:
            // REQ-ENT-7: only a language other than American English has this label, so it
            // always has a language to name (R1-26).
            String(
                localized: originalLabel(LanguageNames.englishName(of: pronunciation.language)))

        case .common, .also, .american, .derived, .derivedMain, .aiAnswer, .guess:
            nil
        }
    }

    /// What stands beside a sound of "Also said" (REQ-UI-11): whose it is, or its label when that
    /// does not say it already, then its note.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The text, such as "Nancy, France"; nil when there is nothing to say.
    public static func aside(of pronunciation: CardPronunciation) -> String? {
        let own = pronunciation.whose.isEmpty ? label(of: pronunciation).map { [$0] } ?? [] : []
        let parts = pronunciation.whose + own + [pronunciation.note].compactMap(\.self)
        return parts.isEmpty ? nil : joinedBySemicolons(parts)
    }

    /// An engine's name on a guess's source line (D-259).
    ///
    /// - Parameter source: A source code.
    /// - Returns: "Small on-phone model" for the small model (D-259), "Apple Intelligence" for
    ///   Apple's on-phone model (D-267); nil for any other code.
    public static func engineName(of source: SourceCode) -> String? {
        engineNameText(of: source).map { String(localized: $0) }
    }

    /// A pronunciation's source names, in their order, joined by commas (REQ-UI-12, D-130).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The line, such as "Misaki (gold), AmEPD, CMUdict".
    public static func sourceLine(of pronunciation: CardPronunciation) -> String {
        let names = pronunciation.sourceNames
        // R1-25: the comma is in the String Catalog, as a pattern of two names.
        return names.dropFirst().reduce(names.first ?? "") { line, name in
            String(localized: commaJoin(line, name))
        }
    }

    /// A pronunciation's IPA between slashes (REQ-UI-11).
    ///
    /// - Parameter ipa: The IPA.
    /// - Returns: The IPA between slashes.
    public static func slashed(_ ipa: String) -> String {
        String(localized: slashedText(ipa))
    }

    /// A pronunciation's IPA as the card shows it: an American one between slashes, an
    /// original-language one without them (REQ-UI-11, D-168).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The IPA as shown.
    public static func ipa(of pronunciation: CardPronunciation) -> String {
        pronunciation.language.isAmericanEnglish ? slashed(pronunciation.ipa) : pronunciation.ipa
    }

    /// The Debug line under the suggestions: the last search's time and the key list's load
    /// time and size (REQ-UI-24, D-240).
    ///
    /// A Release build never shows it.
    ///
    /// - Parameter times: The figures.
    /// - Returns: The line, such as "Search 1.2 ms; key list 176.0 ms, 11.3 MB".
    public static func suggestionLine(of times: SuggestionTimes) -> String {
        let search = milliseconds(times.search)
        guard let load = times.listLoad, let bytes = times.listBytes else {
            return String(localized: searchLoadingText(search))
        }
        let size = (Double(bytes) / bytesPerMegabyte).formatted(oneDecimal)
        return String(localized: searchLoadedText(search, load: milliseconds(load), size: size))
    }

    /// The Debug line under the cards: the last lookup's time from the submit until its first
    /// card was on screen (REQ-UI-24, P-DEV-4, D-369).
    ///
    /// A Release build never shows it.
    ///
    /// - Parameter time: The time.
    /// - Returns: The line, such as "Lookup 12.3 ms until the first card".
    public static func lookupLine(of time: Duration) -> String {
        String(localized: lookupLineText(milliseconds(time)))
    }

    /// A duration in milliseconds, with one decimal place.
    ///
    /// - Parameter duration: The duration.
    /// - Returns: The number, without its unit.
    private static func milliseconds(_ duration: Duration) -> String {
        let (seconds, attoseconds) = duration.components
        let value =
            Double(seconds) * millisecondsPerSecond
            + Double(attoseconds) / attosecondsPerMillisecond
        return value.formatted(oneDecimal)
    }
}
