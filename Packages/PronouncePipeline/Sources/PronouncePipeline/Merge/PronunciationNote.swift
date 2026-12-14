import PronounceKit

/// Writes a pronunciation's note from its tags (REQ-MRG-6, D-110).
internal enum PronunciationNote {
    /// The text between tags.
    private static let tagSeparator = ", "

    /// The text between the other tags and the usages.
    private static let usageSeparator = ": "

    /// The note of a pronunciation with these tags.
    ///
    /// It lists the tags other than usages in the order of P-ENT-3, then the usage texts in
    /// code-point order, after a colon when other tags come first.
    ///
    /// - Parameter tags: The tags.
    /// - Returns: The note, or nil when there are no tags.
    internal static func text(of tags: Set<PronunciationTag>) -> String? {
        var plain: [String] = []
        var usages: [String] = []
        for tag in tags.sorted() {
            if case .usage(let text) = tag {
                usages.append(text)
            } else {
                plain.append(tag.code)
            }
        }
        let parts = [plain, usages].filter { !$0.isEmpty }.map { list in
            list.joined(separator: tagSeparator)
        }
        return parts.isEmpty ? nil : parts.joined(separator: usageSeparator)
    }
}
