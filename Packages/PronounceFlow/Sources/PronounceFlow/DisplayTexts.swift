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

    /// REQ-UI-15: the correction line's start, before the text shown in italics.
    public static var showingResultsFor: LocalizedStringResource {
        LocalizedStringResource(
            "Showing results for", comment: "REQ-UI-15: the correction line, before the correction")
    }

    /// REQ-UI-15: the correction line's button, before the query as typed in italics.
    public static var searchInsteadFor: LocalizedStringResource {
        LocalizedStringResource(
            "Search instead for", comment: "REQ-UI-15: the correction line, before the typed query")
    }

    /// REQ-UI-15: the heading of the "Did you mean" words.
    public static var didYouMean: LocalizedStringResource {
        LocalizedStringResource("Did you mean", comment: "REQ-UI-15: before the offered words")
    }

    /// REQ-UI-15: a built card's detail, before what it was built from in italics (D-248).
    public static var builtFrom: LocalizedStringResource {
        LocalizedStringResource(
            "from", comment: "REQ-UI-15: a built card, before its base or parts")
    }

    /// REQ-UI-15: what joins the parts a composed card names (D-248).
    public static let partJoin = " + "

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

    /// The words of a mark added to a pronunciation's sources (REQ-UI-12, D-126).
    ///
    /// - Parameter flag: The mark.
    /// - Returns: "May be wrong" (D-130) or "Checked".
    public static func text(of flag: PronunciationFlag) -> LocalizedStringResource {
        switch flag {
        case .mayBeWrong:
            LocalizedStringResource(
                "May be wrong", comment: "D-130: the warning on an AI answer or a guess")

        case .checked:
            LocalizedStringResource(
                "Checked", comment: "REQ-UI-12: the mark on a hand-checked pronunciation")
        }
    }

    /// The text of a pronunciation's label (P-ENT-2); an original-language one names its
    /// language (D-129).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The label's text.
    public static func label(of pronunciation: CardPronunciation) -> String {
        String(localized: labelText(pronunciation))
    }

    /// The text of a label (P-ENT-2).
    ///
    /// - Parameter pronunciation: The pronunciation whose label it is.
    /// - Returns: Its text.
    private static func labelText(_ pronunciation: CardPronunciation) -> LocalizedStringResource {
        switch pronunciation.label {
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
            // REQ-ENT-7: only a language other than American English has this label, so it
            // always has a language to name (R1-26).
            originalLabel(LanguageNames.englishName(of: pronunciation.language))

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
    public static func kindLine(of card: EntryCard) -> String {
        kindLine(kinds: card.kinds, context: card.context)
    }

    /// The line under a favorite's spelling: its card's line, or, when its copy cannot be read,
    /// its kind, then its context if it has one, as its key keeps them (REQ-UI-17, D-251,
    /// R3-7).
    ///
    /// - Parameter favorite: The favorite.
    /// - Returns: The line, such as "Place · Peabody, Massachusetts".
    public static func kindLine(of favorite: FavoriteItem) -> String {
        guard let card = favorite.card else {
            return kindLine(kinds: [favorite.key.kind], context: favorite.key.context)
        }
        return kindLine(of: card)
    }

    /// A line of kinds, then a context if there is one (REQ-UI-10, D-130).
    ///
    /// - Parameters:
    ///   - kinds: The kinds.
    ///   - context: The context, or empty for none.
    /// - Returns: The line.
    private static func kindLine(kinds: [EntryKind], context: String) -> String {
        let parts =
            kinds.map { String(localized: kindText($0)) } + (context.isEmpty ? [] : [context])
        return parts.dropFirst().reduce(parts.first ?? "") { line, part in
            String(localized: kindJoin(line, part))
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

    /// The line that links a pronunciation to a Wikipedia article (REQ-UI-13, D-159).
    ///
    /// - Parameter article: The article.
    /// - Returns: The line, such as "Wikipedia article: Peabody, Massachusetts".
    public static func articleLine(of article: WikipediaArticle) -> String {
        String(localized: articleText(article.title))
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
