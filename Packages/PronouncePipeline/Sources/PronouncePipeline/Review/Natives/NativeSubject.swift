import PronounceFlow
import PronounceKit

/// A native spelling that a reviewer is asked about: whose it is, and in which language
/// (REQ-REV-16).
internal struct NativeSubject: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `lang`.
        case language = "lang"

        /// `traditional`.
        case traditional = "traditional"

        /// `written`.
        case written = "written"
    }

    /// The language's code.
    internal let language: String

    /// The spelling.
    internal let written: String

    /// Its traditional form, where it has one.
    internal var traditional: String?

    /// The spelling with its language, as a line shows it: "Chinese 韦 (韋)".
    internal var text: String {
        let name = LanguageTag(language).flatMap(LanguageNames.knownName) ?? language
        return "\(name) \(written)" + (traditional.map { " (\($0))" } ?? "")
    }

    /// What names the spelling of one name, whatever else is asked about it.
    ///
    /// - Parameter name: The name.
    /// - Returns: The name's search key, the language, and the spelling.
    internal func identity(of name: String) -> String {
        [SpellingKeys.searchKey(name), language, written].joined(separator: "\t")
    }

    /// The question a second reviewer is asked about the spelling, once one finds it wrong
    /// (REQ-REV-10).
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - popularity: Its popularity.
    /// - Returns: The question.
    internal func proposal(of name: String, popularity: Int) -> ReviewProposal {
        ReviewProposal(
            list: ReviewList.natives.rawValue,
            subject: name,
            about: "is this a way to write the name in its own language? \(text)",
            today: "it is",
            proposed: "it is not",
            popularity: popularity,
            basis: identity(of: name)
        )
    }
}
