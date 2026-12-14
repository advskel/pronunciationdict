import PronounceKit

/// Why a row was rejected or skipped (REQ-IMP-2), so M7's report can count rows by reason and by
/// unreadable symbol (REQ-OUT-2).
internal enum RejectReason: Error, Equatable, CustomStringConvertible {
    /// The row does not have the shape its format requires.
    case malformedRow

    /// AmEPD marks the row as a place or a company (D-99).
    case namesPlaceOrCompany

    /// The notation reader refused the pronunciation (`03` §3).
    case notation(NotationError)

    /// AmEPD marks the row only for varieties of English other than American (D-100).
    case otherVarietyOfEnglish

    /// The record would break a rule of `04` (REQ-REC-1).
    case record(RecordError)

    /// A tag the source's rules do not map: the tag.
    case unknownTag(String)

    /// The reason as a short code, the first column of the log.
    internal var description: String {
        switch self {
        case .malformedRow:
            "malformed row"

        case .namesPlaceOrCompany:
            "place or company (D-99)"

        case .notation(let error):
            Self.reason(for: error)

        case .otherVarietyOfEnglish:
            "other variety of English (D-100)"

        case .record(let error):
            "invalid record: \(error)"

        case .unknownTag(let tag):
            "unknown tag \(tag)"
        }
    }

    /// The symbol to blame, when there is one.
    internal var symbol: String? {
        switch self {
        case .notation(.unreadableSymbol(let symbol)), .notation(.britishOnlySymbol(let symbol)),
            .notation(.invalid(.unknownSymbol(let symbol))):
            symbol

        default:
            nil
        }
    }

    /// Words a reader's refusal.
    ///
    /// - Parameter error: The refusal.
    /// - Returns: The reason.
    private static func reason(for error: NotationError) -> String {
        switch error {
        case .unreadableSymbol, .invalid(.unknownSymbol):
            "unreadable symbol"

        case .britishOnlySymbol:
            "British-only symbol"

        case .invalid(let ipaError):
            "invalid pronunciation: \(ipaError)"

        default:
            "unreadable notation: \(error)"
        }
    }
}
