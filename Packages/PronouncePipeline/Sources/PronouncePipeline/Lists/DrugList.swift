import Foundation

/// The drug words that `gaps` reads: every word of a product's name or active ingredients in
/// the FDA's Drugs@FDA file, ingredients in small letters and brands with a capital, the words
/// in the most products first (D-386).
internal struct DrugList: Equatable {
    /// The words, in the most products first; of two in as many, in code-point order
    /// (REQ-PIPE-2).
    internal let words: [String]

    /// Reads the Drugs@FDA archive (D-386).
    ///
    /// - Parameters:
    ///   - data: The archive's bytes.
    ///   - file: The archive's path, for errors.
    /// - Returns: The list.
    /// - Throws: `PipelineError.unreadableFile` when the archive has no products file or the
    ///   file lacks a column of D-386.
    internal static func read(_ data: Data, file: String) throws(PipelineError) -> Self {
        let member: Data
        do {
            member = try ZipArchive(data: data).member(PipelineConstants.drugProductsMember)
        } catch {
            throw .unreadableFile(file: file, reason: "\(error)")
        }
        // Latin-1 reads any byte, and only a to z is kept.
        guard let text = String(data: member, encoding: .isoLatin1) else {
            throw .unreadableFile(file: file, reason: "not Latin-1")
        }
        let rows = text.split(whereSeparator: \.isNewline)
            .map { $0.split(separator: "\t", omittingEmptySubsequences: false) }
        guard let header = rows.first,
            let nameIndex = header.firstIndex(of: Substring(PipelineConstants.drugNameColumn)),
            let ingredientIndex = header.firstIndex(
                of: Substring(PipelineConstants.drugIngredientColumn))
        else {
            throw .unreadableFile(file: file, reason: "a column of D-386 is missing")
        }
        var counts: [String: Int] = [:]
        var ingredients: Set<String> = []
        for row in rows.dropFirst() where row.count > max(nameIndex, ingredientIndex) {
            let ingredientWords = words(in: String(row[ingredientIndex]))
            ingredients.formUnion(ingredientWords)
            for word in Set(ingredientWords + words(in: String(row[nameIndex]))) {
                counts[word, default: 0] += 1
            }
        }
        let ordered = counts.sorted { first, second in
            first.value != second.value
                ? first.value > second.value
                : first.key.unicodeScalars.lexicographicallyPrecedes(second.key.unicodeScalars)
        }
        // D-386: a word of an ingredient is a generic name, in small letters; any other word is
        // a brand's, with a capital first letter.
        return Self(
            words: ordered.map { word, _ in
                ingredients.contains(word) ? word : word.prefix(1).uppercased() + word.dropFirst()
            })
    }

    /// The words of a product's name or ingredients, in small letters: each run of at least
    /// D-386's letters, a to z, except a biosimilar's suffix after a hyphen.
    ///
    /// - Parameter text: The name or ingredients, such as "ADALIMUMAB-AATY".
    /// - Returns: The words, such as ["adalimumab"].
    internal static func words(in text: String) -> [String] {
        var found: [String] = []
        var run = ""
        var afterHyphen = false
        var previous: Character?
        for character in text.lowercased() + " " {
            if character.isASCII, character.isLetter {
                if run.isEmpty {
                    afterHyphen = previous == "-"
                }
                run.append(character)
            } else if !run.isEmpty {
                let isSuffix = afterHyphen && run.count == PipelineConstants.biosimilarSuffixLetters
                if run.count >= PipelineConstants.drugWordFewestLetters, !isSuffix {
                    found.append(run)
                }
                run = ""
            }
            previous = character
        }
        return found
    }
}
