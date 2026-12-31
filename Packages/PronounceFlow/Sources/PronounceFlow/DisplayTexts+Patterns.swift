import Foundation
import PronounceFallback
import PronounceKit

/// The screen texts that hold a value, each made here as a key of the String Catalog with a
/// place for the value (REQ-UI-4, R3-8).
///
/// Every text `DisplayTexts` gives as a `String` is filled from one of these, so a test can read
/// the key the code makes and fail when the catalog lacks it.
extension DisplayTexts {
    /// P-ENT-2: the label `original`, after its language's name (D-129).
    ///
    /// - Parameter language: The language's name.
    /// - Returns: The text, such as "Italian (original)".
    internal static func originalLabel(_ language: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(language) (original)",
            comment: "P-ENT-2: the label original, after the language's name")
    }

    /// REQ-UI-11: a name of which only the language is known (D-473).
    ///
    /// - Parameter language: The language's name.
    /// - Returns: The text, such as "Slovak name".
    internal static func languageNameText(_ language: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(language) name", comment: "REQ-UI-11: a name of which only the language is known")
    }

    /// REQ-UI-11: a native spelling and its sound (D-472).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ipa: Its IPA, without slashes.
    /// - Returns: The text, such as "高橋 ta̠ka̠ha̠ɕi".
    internal static func nativeSoundText(_ spelling: String, _ ipa: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource(
            "\(spelling) \(ipa)", comment: "REQ-UI-11: a native spelling, then its IPA")
    }

    /// REQ-UI-10: a word's parts of speech, then which use it is (D-437, D-440).
    ///
    /// - Parameters:
    ///   - sense: The parts of speech.
    ///   - explainer: Which use it is.
    /// - Returns: The text, such as "noun (fish)".
    internal static func explainedUse(_ sense: String, _ explainer: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource(
            "\(sense) (\(explainer))",
            comment: "REQ-UI-10: a word's part of speech, then which use of the word it is")
    }

    /// REQ-UI-10: a meaning's spelling, whose capitals are not the card's, then what names it
    /// (D-530).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - title: What names the meaning.
    /// - Returns: The text, such as "Route · surname".
    internal static func spelledTitle(_ spelling: String, _ title: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource(
            "\(spelling) · \(title)",
            comment: "REQ-UI-10: a name with its capitals, then what it is, on a small word's card")
    }

    /// REQ-UI-34: under three or more main sounds of a card (D-541).
    ///
    /// - Parameter count: How many.
    /// - Returns: The text, such as "All 3 are common in the US".
    internal static func allCommonText(_ count: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "All \(count) are common in the US",
            comment: "REQ-UI-34: under three or more sounds that are about as common")
    }

    /// REQ-UI-10, REQ-UI-11: two meanings of a line, or two notes, with a semicolon between them.
    ///
    /// - Parameters:
    ///   - first: The parts so far.
    ///   - second: The next part.
    /// - Returns: The text, such as "Lima, Ohio; Lima, New York".
    internal static func semicolonJoin(_ first: String, _ second: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource(
            "\(first); \(second)", comment: "REQ-UI-10: a semicolon between two meanings")
    }

    /// REQ-UI-10: the button that opens the full list of a kind's meanings.
    ///
    /// - Parameter count: How many meanings the line does not name.
    /// - Returns: The text, such as "16 more".
    internal static func moreText(_ count: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(count) more", comment: "REQ-UI-10: opens the full list of a kind's meanings")
    }

    /// REQ-UI-11: a meaning whose place says the card's sound locally.
    ///
    /// - Parameter title: What names the meaning.
    /// - Returns: The text, such as "Worcester, Massachusetts (local)".
    internal static func localText(_ title: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(title) (local)", comment: "REQ-UI-11: a place whose local pronunciation this is")
    }

    /// REQ-UI-11: a meaning whose person says the card's sound of their own name.
    ///
    /// - Parameter title: What names the meaning.
    /// - Returns: The text, such as "Ed Koch (own pronunciation)".
    internal static func ownPronunciationText(_ title: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(title) (own pronunciation)",
            comment: "REQ-UI-11: a person whose own pronunciation this is")
    }

    /// REQ-UI-10: before the names of a line's next meanings.
    ///
    /// - Parameter names: The names.
    /// - Returns: The text.
    internal static func alsoText(_ names: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "also \(names)", comment: "REQ-UI-10: before the names of a line's next meanings")
    }

    /// D-406: a description the AI wrote, with its mark.
    ///
    /// - Parameter detail: The description.
    /// - Returns: The text, such as "Country in Europe (AI)".
    internal static func byAIText(_ detail: String) -> LocalizedStringResource {
        LocalizedStringResource("\(detail) (AI)", comment: "D-406: a description the AI wrote")
    }

    /// D-406, REQ-A11Y-1: what VoiceOver says for a description the AI wrote.
    ///
    /// - Parameter detail: The description.
    /// - Returns: The text, such as "Country in Europe, written by AI".
    internal static func spokenByAIText(_ detail: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(detail), written by AI",
            comment: "D-406: VoiceOver's reading of a description the AI wrote")
    }

    /// D-130, D-252: two parts with a comma between them (R1-25).
    ///
    /// - Parameters:
    ///   - first: The first part.
    ///   - second: The second part.
    /// - Returns: The text, such as "AmEPD, CMUdict".
    internal static func commaJoin(_ first: String, _ second: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(first), \(second)", comment: "D-130, D-252: a comma between two parts")
    }

    /// REQ-UI-11: IPA between slashes.
    ///
    /// - Parameter ipa: The IPA.
    /// - Returns: The text, such as "/ɹoʊz/".
    internal static func slashedText(_ ipa: String) -> LocalizedStringResource {
        LocalizedStringResource("/\(ipa)/", comment: "REQ-UI-11: IPA between slashes")
    }

    /// D-378: the source line of a pronunciation with one source.
    ///
    /// - Parameter name: The source's name.
    /// - Returns: The line, such as "Source: Wikipedia".
    internal static func oneSourceText(_ name: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "Source: \(name)", comment: "D-378: the source line of a pronunciation with one source")
    }

    /// D-378: the source line of a pronunciation with several sources.
    ///
    /// - Parameter names: The sources' names, joined by commas.
    /// - Returns: The line, such as "Sources: Wikipedia, CMUdict".
    internal static func sourcesText(_ names: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "Sources: \(names)",
            comment: "D-378: the source line of a pronunciation with several sources")
    }

    /// REQ-UI-15: the correction line's first sentence, the correction in italics.
    ///
    /// - Parameter shown: The text the results are for.
    /// - Returns: The text, such as "Showing results for Worcester.".
    internal static func showingResultsText(_ shown: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "Showing results for \(shown).",
            comment: "REQ-UI-15: the correction line, the correction in italics")
    }

    /// REQ-UI-15: the correction line's button, the query as typed in italics.
    ///
    /// - Parameter typed: The query as typed.
    /// - Returns: The text, such as "Search instead for worcseter.".
    internal static func searchInsteadText(_ typed: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "Search instead for \(typed).",
            comment: "REQ-UI-15: the correction line's button, the typed query in italics")
    }

    /// REQ-UI-15: a built card's detail, what it was built from in italics (D-248).
    ///
    /// - Parameter parts: The base, or the parts joined by `partsJoin(_:_:)`.
    /// - Returns: The text, such as "from walk".
    internal static func builtFromText(_ parts: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "from \(parts)", comment: "REQ-UI-15: a built card, before its base or parts")
    }

    /// REQ-UI-15: two parts a composed card names (D-248).
    ///
    /// - Parameters:
    ///   - first: The parts so far.
    ///   - next: The next part.
    /// - Returns: The text, such as "walk + route".
    internal static func partsJoin(_ first: String, _ next: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(first) + \(next)", comment: "REQ-UI-15: between the parts of a composed card")
    }

    /// REQ-A11Y-1: what VoiceOver says for a pronunciation's IPA (D-331).
    ///
    /// - Parameter ipa: The IPA, without slashes.
    /// - Returns: The text, such as "IPA, ˈpibədi".
    internal static func spokenIPAText(_ ipa: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "IPA, \(ipa)", comment: "REQ-A11Y-1: VoiceOver's label of the IPA, then the IPA")
    }

    /// D-294: how far the evaluation run has gone.
    ///
    /// - Parameters:
    ///   - done: The items answered.
    ///   - total: The items in the set.
    /// - Returns: The text, such as "Asked 12 of 361".
    internal static func evaluationProgressText(_ done: String, total: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource(
            "Asked \(done) of \(total)", comment: "D-294: how far the evaluation run has gone")
    }

    /// REQ-UI-24: the Debug line while the key list loads.
    ///
    /// - Parameter search: The last search's milliseconds.
    /// - Returns: The text, such as "Search 1.2 ms; key list loading".
    internal static func searchLoadingText(_ search: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "Search \(search) ms; key list loading",
            comment: "REQ-UI-24: the Debug line while the key list loads")
    }

    /// REQ-UI-24: the Debug line under the cards, with the last lookup's time (D-369).
    ///
    /// - Parameter time: The time in milliseconds, without its unit.
    /// - Returns: The resource.
    internal static func lookupLineText(_ time: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "Lookup \(time) ms until the first card",
            comment: "REQ-UI-24: the Debug line under the cards with the last lookup's time")
    }

    /// REQ-UI-24: the Debug line with the key list's load time and size.
    ///
    /// - Parameters:
    ///   - search: The last search's milliseconds.
    ///   - load: The key list's load time in milliseconds.
    ///   - size: The key list's size in megabytes.
    /// - Returns: The text, such as "Search 1.2 ms; key list 176.0 ms, 11.3 MB".
    internal static func searchLoadedText(_ search: String, load: String, size: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource(
            "Search \(search) ms; key list \(load) ms, \(size) MB",
            comment: "REQ-UI-24: the Debug line with the key list's load time and size")
    }

    /// D-257: a source's license line on Data Sources.
    ///
    /// - Parameter name: The license's name.
    /// - Returns: The text, such as "License: CC BY-SA 4.0".
    internal static func licenseText(_ name: String) -> LocalizedStringResource {
        LocalizedStringResource("License: \(name)", comment: "D-257: a source's license")
    }

    /// D-257: About's line of the app's version.
    ///
    /// - Parameters:
    ///   - version: The version.
    ///   - build: The build.
    /// - Returns: The text, such as "App version 1.0 (1)".
    internal static func appVersionText(_ version: String, build: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource("App version \(version) (\(build))", comment: "D-257: About")
    }

    /// D-257: About's line of the dictionary's data version.
    ///
    /// - Parameter version: The data version.
    /// - Returns: The text, such as "Dictionary version 2026-12-16.2".
    internal static func dictionaryVersionText(_ version: String) -> LocalizedStringResource {
        LocalizedStringResource("Dictionary version \(version)", comment: "D-257: About")
    }

    /// D-252: the copied line of a card without a context.
    ///
    /// - Parameters:
    ///   - spelling: The card's spelling.
    ///   - said: Its first pronunciation, as `saidPart(of:)` writes it.
    /// - Returns: The text, such as "live: /laɪv/, LĪV".
    internal static func copiedText(_ spelling: String, said: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(spelling): \(said)", comment: "D-252: the copied line of a card without a context")
    }

    /// D-252: the copied line of a card with a context.
    ///
    /// - Parameters:
    ///   - spelling: The card's spelling.
    ///   - context: Its context.
    ///   - said: Its first pronunciation, as `saidPart(of:)` writes it.
    /// - Returns: The text, such as "Peabody (Peabody, Massachusetts): /ˈpibədi/, PEE-buh-dee".
    internal static func copiedText(_ spelling: String, context: String, said: String)
        -> LocalizedStringResource
    {
        LocalizedStringResource(
            "\(spelling) (\(context)): \(said)",
            comment: "D-252: the copied line of a card with a context")
    }

    /// D-252: the copied line of a guess or an AI answer, with its warning at the end.
    ///
    /// - Parameter line: The copied line.
    /// - Returns: The text, such as "blorf: /blɔɹf/, BLORF (may be wrong)".
    internal static func mayBeWrongEnding(_ line: String) -> LocalizedStringResource {
        LocalizedStringResource(
            "\(line) (may be wrong)",
            comment: "D-252: the end of the copied line of a guess or an AI answer")
    }

    /// An engine's name on a guess's source line (D-259, D-267).
    ///
    /// - Parameter source: A source code.
    /// - Returns: The name's text; nil for a code that is no engine's.
    internal static func engineNameText(of source: SourceCode) -> LocalizedStringResource? {
        switch source {
        case SmallModelEngine.code:
            LocalizedStringResource(
                "Small on-phone model", comment: "D-259: the small model, as a guess's source")

        case AppleModelEngine.code:
            LocalizedStringResource(
                "Apple Intelligence",
                comment: "D-267: Apple's on-phone model, as a guess's source")

        default:
            nil
        }
    }

    /// A license's name in words (D-257).
    ///
    /// - Parameter code: The license as the dictionary's `source` table stores it.
    /// - Returns: The name's text; nil for a code the manifest does not use.
    internal static func licenseNameText(of code: String) -> LocalizedStringResource? {
        switch code {
        case FlowConstants.ccBySALicense:
            LocalizedStringResource("CC BY-SA 4.0", comment: "D-257: the license CC-BY-SA-4.0")

        case FlowConstants.apacheLicense:
            LocalizedStringResource(
                "Apache License 2.0", comment: "D-257: the license Apache-2.0")

        case FlowConstants.bsdLicense:
            LocalizedStringResource(
                "BSD 2-Clause License", comment: "D-257: the license BSD-2-Clause")

        case FlowConstants.ccZeroLicense:
            LocalizedStringResource(
                "CC0 1.0 (public domain)", comment: "D-257: the license CC0-1.0")

        default:
            nil
        }
    }
}
