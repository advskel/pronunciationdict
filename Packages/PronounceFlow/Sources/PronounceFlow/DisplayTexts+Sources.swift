import Foundation

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// A pronunciation's source line (REQ-UI-12, REQ-UI-13, D-378).
extension DisplayTexts {  // swiftlint:disable:this extension_access_modifier
    /// A pronunciation's source line, its names in rank order (REQ-UI-12, D-378).
    ///
    /// It reads "Source: Wikipedia" for one name, else "Sources: " and the names joined by
    /// commas.
    ///
    /// The name Wikipedia links to the first of the pronunciation's articles, which opens in
    /// the browser (REQ-UI-13, D-159, D-378); no other name is a link. The names are dictionary
    /// or engine names, placed in the sentence, never read as Markdown (REQ-SEC-4).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The line.
    public static func sourceLabel(of pronunciation: CardPronunciation) -> AttributedString {
        let names = pronunciation.sourceNames
        // The names are made from the sources, one for one, in the same order.
        let wikipedia = pronunciation.sources.firstIndex(of: .wikipedia)
        let article = pronunciation.wikipediaArticles.first?.url
        return marking(names) { marks in
            let joined = marks.dropFirst().reduce(marks.first ?? "") { line, name in
                String(localized: commaJoin(line, name))
            }
            return names.count == 1 ? oneSourceText(joined) : sourcesText(joined)
        } style: { index, value in
            if index == wikipedia, let article {
                value.link = article
            }
        }
    }
}
