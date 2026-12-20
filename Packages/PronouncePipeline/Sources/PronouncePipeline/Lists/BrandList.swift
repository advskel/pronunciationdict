import Foundation
import PronounceKit

/// The brands that `gaps` reads: Wikidata's brands and businesses with an English label, their
/// names cleaned, the most Wikipedia editions first (D-386).
internal struct BrandList: Equatable {
    /// One brand of the list.
    internal struct Brand: Equatable {
        /// The name, cleaned by `cleanedName(_:)`.
        internal let name: String

        /// How many Wikipedia editions have an article on it, Wikidata's sitelinks.
        internal let sitelinks: Int
    }

    /// The query's answer, as Wikidata's query service writes it in JSON.
    private struct Answer: Decodable {
        /// The rows.
        let results: Rows
    }

    /// The rows of the query's answer.
    private struct Rows: Decodable {
        /// The rows, each with a value for each name the query selects.
        let bindings: [Row]
    }

    /// One row: the item's English label and its sitelinks.
    private struct Row: Decodable {
        /// The English label.
        let label: Value

        /// The sitelinks, as text.
        let s: Value  // swiftlint:disable:this identifier_name - the query's name for it
    }

    /// One value of a row.
    private struct Value: Decodable {
        /// The value, as text.
        let value: String
    }

    /// The brands, one for each search key, the most sitelinks first; of two with as many, in
    /// code-point order (REQ-PIPE-2).
    internal let brands: [Brand]

    /// Reads the query's answer (D-386).
    ///
    /// - Parameters:
    ///   - data: The answer's bytes, JSON.
    ///   - file: The answer's path, for errors.
    /// - Returns: The list.
    /// - Throws: `PipelineError.unreadableFile` when the answer is not the query's JSON or a
    ///   sitelink count is not a whole number.
    internal static func read(_ data: Data, file: String) throws(PipelineError) -> Self {
        let answer: Answer
        do {
            answer = try JSONDecoder().decode(Answer.self, from: data)
        } catch {
            throw .unreadableFile(file: file, reason: "\(error)")
        }
        var best: [String: Brand] = [:]
        for row in answer.results.bindings {
            guard let sitelinks = Int(row.s.value) else {
                throw .unreadableFile(
                    file: file, reason: "the sitelinks of \(row.label.value) are not a number")
            }
            guard let name = cleanedName(row.label.value) else {
                continue
            }
            // D-386: one brand for each search key, the one with the most sitelinks.
            let brand = Brand(name: name, sitelinks: sitelinks)
            let key = SpellingKeys.searchKey(name)
            if let kept = best[key], !precedes(brand, kept) {
                continue
            }
            best[key] = brand
        }
        return Self(brands: best.values.sorted(by: precedes))
    }

    /// A brand's name as `gaps` lists it, or nil when it is left out (D-386).
    ///
    /// A leading "The" and the legal words at the end are dropped ("The Coca-Cola Company" is
    /// *Coca-Cola*, "Audi AG" *Audi*); a name is left out when it does not begin with a letter,
    /// holds a digit or a mark other than D-386's, or has more than D-386's words.
    ///
    /// - Parameter label: Wikidata's English label.
    /// - Returns: The name, or nil.
    internal static func cleanedName(_ label: String) -> String? {
        var words = label.split(separator: " ").map(String.init)
        while words.count > 1,
            let last = words.last,
            PipelineConstants.brandLegalWords.contains(
                last.lowercased().trimmingCharacters(in: [","]))
        {
            words.removeLast()
        }
        if words.count > 1, words.first?.lowercased() == PipelineConstants.brandLeadingWord {
            words.removeFirst()
        }
        let name = words.joined(separator: " ").trimmingCharacters(in: [","])
        guard let first = name.first, first.isLetter,
            words.count <= PipelineConstants.brandMostWords,
            name.allSatisfy({ character in
                (character.isLetter && !character.isNumber) || character == " "
                    || PipelineConstants.brandMarks.contains(character)
            })
        else {
            return nil
        }
        return name
    }

    /// Whether one brand comes before another: more sitelinks first, then the name in
    /// code-point order.
    ///
    /// - Parameters:
    ///   - first: One brand.
    ///   - second: The other.
    /// - Returns: True when `first` comes first.
    private static func precedes(_ first: Brand, _ second: Brand) -> Bool {
        first.sitelinks != second.sitelinks
            ? first.sitelinks > second.sitelinks
            : first.name.unicodeScalars.lexicographicallyPrecedes(second.name.unicodeScalars)
    }
}
