import Foundation

/// An accepted answer about a description, one line of `data/review/contexts-<n>.jsonl` or
/// `search-<n>.jsonl` (REQ-REV-9).
internal struct DescriptionAnswer: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// The context.
        case context = "context"

        /// The description asked about.
        case description = "description"

        /// The answer.
        case judgment = "is"

        /// The kind.
        case kind = "kind"

        /// The page that settled it.
        case link = "link"

        /// The round of evidence it saw.
        case round = "round"

        /// What that page says.
        case said = "said"

        /// The spelling.
        case spelling = "spelling"

        /// The right description.
        case correction = "to"
    }

    /// How a link begins.
    private static let secureStart = "https://"

    /// The spelling.
    internal let spelling: String

    /// The kind's code.
    internal let kind: String

    /// The context; empty for most.
    internal let context: String

    /// The exact description the answer is about.
    internal let description: String

    /// The answer.
    internal let judgment: DescriptionJudgment

    /// The right description, for one that is wrong.
    internal let correction: String?

    /// The page that settles it: an article, an entry of Wiktionary, or another `https` address;
    /// nil for an open one.
    internal let link: String?

    /// What the evidence said, kept for a correction only, for the second reviewer (REQ-REV-10).
    internal let said: String?

    /// The second round, for an open answer that saw its evidence, so that the description goes to
    /// `search` next (REQ-REV-8, D-449); nil for any other.
    internal var round: EvidenceRound?

    /// What the answer is about.
    internal var key: DescriptionKey {
        DescriptionKey(spelling: spelling, kind: kind, context: context, description: description)
    }

    /// Checks an answer to a line and makes what is saved of it.
    ///
    /// - Parameters:
    ///   - question: The line.
    ///   - judgment: What the answer says.
    ///   - correction: The right description it gives, if any.
    ///   - link: The page it names, if any.
    ///   - said: What the evidence it names says, if the line gave it.
    /// - Returns: The answer to keep, or nil when it breaks a rule: a description confirmed or
    ///   corrected by no page, a confirmed one with a correction, or a correction that is none.
    internal static func checked(
        _ question: DescriptionQuestion,
        judgment: DescriptionJudgment,
        correction: String?,
        link: String?,
        said: String?
    ) -> Self? {
        let isValid =
            switch judgment {
            case .confirmed:
                link.map(isLink) == true && correction == nil

            case .corrected:
                link.map(isLink) == true
                    && correction.map { isCorrection($0, of: question.description) } == true

            case .open:
                correction == nil
            }
        guard isValid else {
            return nil
        }
        return Self(
            spelling: question.spelling,
            kind: question.kind,
            context: question.context,
            description: question.description,
            judgment: judgment,
            correction: correction,
            link: judgment == .open ? nil : link,
            said: judgment == .corrected ? said : nil,
            round: nil
        )
    }

    /// Whether a text can take the place of a description: one line of at most P-CAT-5's
    /// characters, without a control character or the bar that separates a line's cells, and
    /// another text.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - description: The description.
    /// - Returns: True when it can.
    internal static func isCorrection(_ text: String, of description: String) -> Bool {
        !text.isEmpty && text.count <= PipelineConstants.longestCategoryDetail
            && text == text.trimmingCharacters(in: .whitespaces)
            && !text.contains("|") && !hasControl(text)
            && ExactText(text) != ExactText(description)
    }

    /// Whether a text is an address a card's description can be traced to: `https`, a host, and
    /// no space (REQ-REV-9, REQ-SEC-5).
    ///
    /// - Parameter text: The text.
    /// - Returns: True when it is.
    internal static func isLink(_ text: String) -> Bool {
        guard text.hasPrefix(secureStart), !text.contains(where: \.isWhitespace),
            !hasControl(text), let host = URL(string: text)?.host()
        else {
            return false
        }
        return host.contains(".") && !host.hasPrefix(".") && !host.hasSuffix(".")
    }

    /// Whether a text has a character an entry may not have (REQ-REC-3).
    ///
    /// - Parameter text: The text.
    /// - Returns: True when it has a control, format, or separator character.
    private static func hasControl(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            switch scalar.properties.generalCategory {
            case .control, .format, .lineSeparator, .paragraphSeparator:
                true

            default:
                false
            }
        }
    }
}
