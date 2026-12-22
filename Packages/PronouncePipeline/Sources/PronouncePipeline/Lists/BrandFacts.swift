import Foundation
import PronounceKit

/// What Wikidata says of the brands and businesses of `BrandList`: a short description, and
/// whether one is an organization of another sort, such as a football club (REQ-CAT-1, D-399).
///
/// The descriptions are Wikidata's own (CC0), written by people, so the app shows them without
/// the mark an AI's have (D-406).
internal enum BrandFacts {
    /// Descriptions that say no more than the kind does.
    private static let emptyDescriptions: Set<String> = [
        "company", "business", "brand", "trademark", "enterprise", "business enterprise",
        "corporation",
    ]

    /// Reads the query's answer.
    ///
    /// Each name is cleaned as `BrandList` cleans it, and of the items with one search key the
    /// one in the most Wikipedia editions counts, as there (D-386).
    ///
    /// - Parameters:
    ///   - data: The answer's bytes, JSON.
    ///   - file: The answer's path, for errors.
    /// - Returns: What it says, by search key.
    /// - Throws: `PipelineError.unreadableFile` when the answer is not the query's JSON.
    internal static func read(_ data: Data, file: String) throws(PipelineError)
        -> [String: BrandFact]
    {
        var best: [String: (name: String, row: WikidataRows.Row)] = [:]
        for row in try WikidataRows.read(data, file: file).rows {
            guard let name = BrandList.cleanedName(row.label) else {
                continue
            }
            let key = SpellingKeys.searchKey(name)
            if let kept = best[key], !precedes(row, kept.row) {
                continue
            }
            best[key] = (name, row)
        }
        return best.mapValues { name, row in
            BrandFact(
                name: name,
                category: ListCategory(
                    kind: row.isOrganization ? .organization : .brand,
                    detail: row.description.flatMap(detail)
                )
            )
        }
    }

    /// A description as an entry's detail, with a capital first as Wikipedia's have, or nil when
    /// it says nothing or breaks a text rule (REQ-REC-3).
    ///
    /// - Parameter description: Wikidata's description.
    /// - Returns: The detail, or nil.
    internal static func detail(_ description: String) -> String? {
        let text = description.trimmingCharacters(in: .whitespacesAndNewlines)
        // D-423: a description that is long, or speaks for the company, is an advertisement.
        let words = text.lowercased().split { !$0.isLetter }.map(String.init)
        guard let first = text.first, !emptyDescriptions.contains(text.lowercased()),
            !text.contains(where: \.isNewline),
            text.count <= PipelineConstants.longestBrandDetail,
            !words.contains(where: PipelineConstants.companyWords.contains)
        else {
            return nil
        }
        return first.uppercased() + text.dropFirst()
    }

    /// Whether one item counts before another of the same search key: more Wikipedia editions,
    /// then the first address in code-point order (REQ-PIPE-2).
    ///
    /// - Parameters:
    ///   - first: One item.
    ///   - second: The other.
    /// - Returns: True when `first` counts.
    private static func precedes(_ first: WikidataRows.Row, _ second: WikidataRows.Row) -> Bool {
        first.count != second.count
            ? first.count > second.count : first.item.precedesInCodePoints(second.item)
    }
}
