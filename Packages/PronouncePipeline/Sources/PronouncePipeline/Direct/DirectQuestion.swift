/// One line of a direct list: a name, and where its bearers live (REQ-GEN-12).
internal struct DirectQuestion: Hashable, Sendable {
    /// What parts the name and the countries, for the model.
    private static let separator = " | "

    /// The name.
    internal let name: String

    /// The countries, at most P-GEN-13's, or empty when no source tells one.
    internal let hint: String

    /// The line as the model gets it.
    internal var text: String { hint.isEmpty ? name : name + Self.separator + hint }

    /// The line as the list's file holds it.
    internal var row: String { "\(name)\t\(hint)" }

    /// Reads a list: a name and a hint a line, tab-separated, in the order to ask.
    ///
    /// - Parameter text: The file's text.
    /// - Returns: The questions, each name once.
    internal static func list(_ text: String) -> [Self] {
        var seen: Set<ExactText> = []
        return text.split(whereSeparator: \.isNewline).compactMap { line in
            let cells = line.split(separator: "\t", omittingEmptySubsequences: false)
            let spelling = String(cells[0]).trimmingSpaces
            // A bar would break the short form.
            guard !spelling.isEmpty, !spelling.contains("|"),
                seen.insert(ExactText(spelling)).inserted
            else {
                return nil
            }
            return Self(name: spelling, hint: cells.count > 1 ? String(cells[1]) : "")
        }
    }
}
