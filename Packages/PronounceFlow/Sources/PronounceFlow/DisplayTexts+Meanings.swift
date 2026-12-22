import Foundation

/// The lines of what a card names, as shown and as VoiceOver says them (REQ-UI-10, REQ-UI-11,
/// REQ-A11Y-1, D-396, D-406).
///
/// Contexts and details are dictionary text, placed in the sentence as they are, never read as
/// Markdown (REQ-SEC-4).
extension DisplayTexts {
    /// How a line is given.
    public enum Reading: Sendable {
        /// As the screen shows it: an AI's description ends with "(AI)".
        case shown

        /// As VoiceOver says it: an AI's description ends with ", written by AI".
        case spoken
    }

    /// REQ-UI-10: the button that closes a kind's full list.
    public static var showLess: LocalizedStringResource {
        LocalizedStringResource("Show less", comment: "REQ-UI-10: closes a kind's full list")
    }

    /// The line of one kind on a card: the kind, then what names its meanings, at most P-CAT-7 of
    /// them, with semicolons between them (REQ-UI-10).
    ///
    /// - Parameters:
    ///   - line: The kind's meanings.
    ///   - reading: Whether the line is shown or spoken.
    /// - Returns: The line, such as "Place · Lima, Ohio; Lima, New York".
    public static func namesLine(of line: KindMeanings, _ reading: Reading = .shown) -> String {
        let titles = line.shown.compactMap { title(of: $0, reading) }
        guard !titles.isEmpty else {
            return kindName(of: line.kind)
        }
        return String(localized: kindJoin(kindName(of: line.kind), joinedBySemicolons(titles)))
    }

    /// What names a meaning after its kind: its context, or its detail in the context's place,
    /// then the label the card's pronunciation lost (REQ-UI-10, REQ-UI-11).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "Worcester, Massachusetts (local)"; nil for a meaning that
    ///   is only its kind.
    public static func title(of meaning: CardMeaning, _ reading: Reading = .shown) -> String? {
        guard let title = meaning.title else {
            return nil
        }
        let isFromAI = meaning.showsDetailAsTitle && meaning.isDetailFromAI
        let marked = isFromAI ? markedAsAI(title, reading) : title
        switch meaning.lostLabel {
        case .local:
            return String(localized: localText(marked))

        case .own:
            return String(localized: ownPronunciationText(marked))

        default:
            return marked
        }
    }

    /// The detail of a meaning whose context names it (REQ-UI-10).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The detail, marked when the AI wrote it (D-406); nil when there is none, or
    ///   when `title(of:_:)` gives it.
    public static func detail(of meaning: CardMeaning, _ reading: Reading = .shown) -> String? {
        meaning.detailBesideTitle.map { detail in
            meaning.isDetailFromAI ? markedAsAI(detail, reading) : detail
        }
    }

    /// The first line of what a favorite names: its card's, or, when its copy cannot be read, its
    /// kind, then its context if it has one, as its row keeps them (REQ-UI-17, D-251, R3-7).
    ///
    /// - Parameters:
    ///   - favorite: The favorite.
    ///   - reading: Whether the line is shown or spoken.
    /// - Returns: The line, such as "Place · Peabody, Massachusetts".
    public static func namesLine(of favorite: FavoriteItem, _ reading: Reading = .shown)
        -> String
    {
        let row = CardMeaning(kind: favorite.key.kind, context: favorite.key.context)
        let line = favorite.card?.names.first ?? KindMeanings(kind: row.kind, meanings: [row])
        return namesLine(of: line, reading)
    }

    /// The button under a kind's line that opens the full list of its meanings (REQ-UI-10).
    ///
    /// - Parameter line: The kind's meanings, more than P-CAT-7.
    /// - Returns: The text, such as "16 more".
    public static func moreButton(for line: KindMeanings) -> String {
        String(localized: moreText(line.hiddenCount.formatted()))
    }

    /// What VoiceOver says for the button that opens or closes a kind's full list: its text, then
    /// the kind (REQ-A11Y-1).
    ///
    /// - Parameters:
    ///   - line: The kind's meanings.
    ///   - isOpen: Whether the list is open, so that the button closes it.
    /// - Returns: The label, such as "16 more, Person" or "Show less, Person".
    public static func spokenListButton(for line: KindMeanings, isOpen: Bool) -> String {
        let text = isOpen ? String(localized: showLess) : moreButton(for: line)
        return String(localized: commaJoin(text, kindName(of: line.kind)))
    }

    /// Joins parts with semicolons: a line's meanings, or a pronunciation's notes (REQ-UI-10,
    /// REQ-UI-11).
    ///
    /// - Parameter parts: The parts.
    /// - Returns: The text; empty for no part.
    internal static func joinedBySemicolons(_ parts: [String]) -> String {
        parts.dropFirst().reduce(parts.first ?? "") { line, part in
            String(localized: semicolonJoin(line, part))
        }
    }

    /// A detail the AI wrote, with its mark (D-406).
    ///
    /// - Parameters:
    ///   - detail: The detail.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "Country in Europe (AI)".
    private static func markedAsAI(_ detail: String, _ reading: Reading) -> String {
        switch reading {
        case .shown:
            String(localized: byAIText(detail))

        case .spoken:
            String(localized: spokenByAIText(detail))
        }
    }
}
