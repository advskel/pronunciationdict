import PronounceFlow
import PronounceKit

/// One meaning of a spelling as a line of the review tells it (REQ-REV-5): one entry of the
/// dictionary.
internal struct ReviewMeaning: Codable, Hashable, Sendable {
    /// What stands between the parts of a meaning.
    private static let partSeparator = " · "

    /// What marks a name that is asked for the nearest an American can come to it (REQ-REV-17).
    internal static let worldMark = "from around the world"

    /// What follows a description the AI wrote (D-406).
    private static let detailMark = " (AI)"

    /// Its place in its group's own order, from 1 (`ReviewGroup`).
    internal let place: Int

    /// The code of its kind.
    internal var kind: String

    /// Its spelling, where the line's own does not tell it; empty otherwise.
    internal let spelling: String

    /// The codes of its sense, for a split word.
    internal let sense: [String]

    /// Its context, if any.
    internal var context: String

    /// Its description, if any.
    internal var detail: String?

    /// Whether the AI wrote the description (D-406).
    internal var isDetailFromAI: Bool

    /// What the line says of it besides, if anything: `worldMark` for a name that is asked for the
    /// nearest an American can come to it (REQ-REV-17).
    internal var mark: String?

    /// Its sounds, as places in the line's, in no order that tells which is first today.
    internal var sounds: [Int]

    /// The meaning in words, as the app names what it is (P-ENT-1, REQ-UI-10).
    ///
    /// - Parameter isMarked: Whether a description of the AI's has its mark.
    /// - Returns: The text, without a vertical bar.
    internal func text(isMarked: Bool) -> String {
        let name = EntryKind(code: kind).map(DisplayTexts.kindName) ?? kind
        let uses = DisplayTexts.senseText(of: [sense.compactMap(PronunciationTag.init(code:))])
        let told = detail.map { $0 + (isDetailFromAI && isMarked ? Self.detailMark : "") } ?? ""
        return [name, spelling, uses, context, told, mark ?? ""]
            .filter { !$0.isEmpty }
            .joined(separator: Self.partSeparator)
            .replacing("|", with: "/")
    }

    /// The meaning as a fix has it (REQ-REV-12).
    ///
    /// - Parameter fix: The fix.
    /// - Returns: The meaning, whose series goes when it is fiction no more.
    internal func fixed(by fix: ReviewFix) -> Self {
        var meaning = self
        let newKind = fix.kind ?? kind
        let fiction = EntryKind.fiction.code
        meaning.kind = newKind
        meaning.context = fix.series ?? (kind == fiction && newKind != fiction ? "" : context)
        meaning.detail = fix.detail ?? detail
        return meaning
    }
}
