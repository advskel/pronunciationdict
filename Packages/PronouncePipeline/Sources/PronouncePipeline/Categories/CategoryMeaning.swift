import PronounceKit

/// One thing a spelling names, as an answer of the category pass gives it (REQ-CAT-2).
internal struct CategoryMeaning: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `detail`.
        case detail = "detail"

        /// `ipa`.
        case ipa = "ipa"

        /// `kind`, a kind's code.
        case kindCode = "kind"

        /// `series`.
        case series = "series"

        /// `spelling`.
        case spelling = "spelling"
    }

    /// The kind's code (P-ENT-1).
    internal let kindCode: String

    /// A short description, if any; never for a `person` (D-406).
    internal let detail: String?

    /// The series a `fiction` meaning comes from.
    internal let series: String?

    /// The pronunciation whose sound the meaning has.
    internal let ipa: String

    /// The spelling with the capitals of this meaning, when they are not the answer's: *Polish*
    /// the language beside *polish*.
    internal let spelling: String?

    /// The kind; `word` for a code that names none, which a checked answer never has.
    internal var kind: EntryKind { EntryKind(code: kindCode) ?? .word }

    /// The context of the meaning's entry: its series, or none (D-395).
    internal var context: String { kind == .fiction ? series ?? "" : "" }

    /// Makes a meaning.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - ipa: The pronunciation.
    ///   - detail: The description, if any.
    ///   - series: The series, for `fiction`.
    ///   - spelling: The spelling with this meaning's capitals, when they are its own.
    internal init(
        kind: EntryKind,
        ipa: String,
        detail: String?,
        series: String?,
        spelling: String?
    ) {
        kindCode = kind.code
        self.ipa = ipa
        self.detail = detail
        self.series = series
        self.spelling = spelling
    }
}
