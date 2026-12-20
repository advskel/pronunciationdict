import Foundation

/// The lines that show dictionary text or the query in italics inside a sentence of the String
/// Catalog (REQ-UI-4, REQ-UI-15), and what VoiceOver says (REQ-A11Y-1, D-331).
///
/// The whole sentence is one key of the catalog, its punctuation included, so a translation
/// may order it as its language needs; the values are marked as emphasized afterwards, never
/// read as Markdown (REQ-SEC-4).
extension DisplayTexts {
    /// REQ-UI-15: "Showing results for *Worcester*.".
    ///
    /// - Parameter shown: The text the results are for.
    /// - Returns: The line, the text in italics.
    public static func showingResults(for shown: String) -> AttributedString {
        emphasizing([shown]) { showingResultsText($0[0]) }
    }

    /// REQ-UI-15: "Search instead for *worcseter*.", the correction line's button.
    ///
    /// - Parameter typed: The query as typed.
    /// - Returns: The line, the query in italics.
    public static func searchInstead(for typed: String) -> AttributedString {
        emphasizing([typed]) { searchInsteadText($0[0]) }
    }

    /// REQ-UI-15: "from *walk*" or "from *walk* + *route*", a built card's detail (D-248).
    ///
    /// - Parameter parts: What the card was built from; not empty.
    /// - Returns: The line, each part in italics.
    public static func builtFromLine(_ parts: [String]) -> AttributedString {
        emphasizing(parts) { marks in
            let joined = marks.dropFirst().reduce(marks.first ?? "") { line, part in
                String(localized: partsJoin(line, part))
            }
            return builtFromText(joined)
        }
    }

    /// REQ-A11Y-1: what VoiceOver says for an IPA, "IPA, ˈpibədi" (D-331).
    ///
    /// - Parameter ipa: The IPA, without slashes.
    /// - Returns: The label.
    public static func spokenIPA(_ ipa: String) -> String {
        String(localized: spokenIPAText(ipa))
    }

    /// A sentence of the catalog with values in italics.
    ///
    /// - Parameters:
    ///   - values: The values.
    ///   - sentence: Makes the sentence from the values, or from marks in their place.
    /// - Returns: The sentence, its values emphasized.
    private static func emphasizing(
        _ values: [String], sentence: ([String]) -> LocalizedStringResource
    ) -> AttributedString {
        marking(values, sentence: sentence) { _, value in
            value.inlinePresentationIntent = .emphasized
        }
    }

    /// A sentence of the catalog with each value styled in its place.
    ///
    /// The sentence is made with a mark in place of each value, so the values are found by
    /// their place, never by a search that a word of the sentence could match; then each mark
    /// becomes its value, styled. A mark a translation left out leaves its value out.
    ///
    /// - Parameters:
    ///   - values: The values.
    ///   - sentence: Makes the sentence from the values, or from marks in their place.
    ///   - style: Styles the value at an index.
    /// - Returns: The sentence, its values styled.
    internal static func marking(
        _ values: [String],
        sentence: ([String]) -> LocalizedStringResource,
        style: (Int, inout AttributedString) -> Void
    ) -> AttributedString {
        let marks = values.indices.map { "\u{E000}\($0)\u{E001}" }
        var rest = Substring(String(localized: sentence(marks)))
        var line = AttributedString()
        while let start = rest.firstIndex(of: "\u{E000}"),
            let end = rest[start...].firstIndex(of: "\u{E001}"),
            let index = Int(rest[rest.index(after: start)..<end]), values.indices.contains(index)
        {
            line += AttributedString(rest[..<start])
            var value = AttributedString(values[index])
            style(index, &value)
            line += value
            rest = rest[rest.index(after: end)...]
        }
        line += AttributedString(rest)
        return line
    }
}
