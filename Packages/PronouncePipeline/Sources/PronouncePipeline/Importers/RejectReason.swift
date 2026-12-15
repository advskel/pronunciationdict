import PronounceKit

/// Why a row was rejected or skipped (REQ-IMP-2), so M7's report can count rows by reason and by
/// unreadable symbol (REQ-OUT-2).
internal enum RejectReason: Error, Equatable, CustomStringConvertible {
    /// Wiktionary gives the entry as an affix, which is skipped (D-142).
    case affix

    /// The pronunciation is written for British English (D-141).
    case britishTranscription

    /// The row does not have the shape its format requires.
    case malformedRow

    /// AmEPD marks the row as a place or a company (D-99).
    case namesPlaceOrCompany

    /// The notation reader refused the pronunciation (`03` §3).
    case notation(NotationError)

    /// An untagged pronunciation carries a note, so it is not untagged (D-140).
    case notedUntagged

    /// The original-language pronunciation breaks `03` §6 (D-151).
    case originalIPA(OriginalIPAError)

    /// The original language is refused: its code, as written (D-151).
    case originalLanguage(String)

    /// Every pronunciation of the entry is tagged only for another accent (A-7, D-140).
    case otherAccentOnly

    /// AmEPD marks the row only for varieties of English other than American (D-100).
    case otherVarietyOfEnglish

    /// A qualifier skips the pronunciation: the qualifier (D-140).
    case qualifier(String)

    /// The record would break a rule of `04` (REQ-REC-1).
    case record(RecordError)

    /// A tag the source's rules do not map: the tag.
    case unknownTag(String)

    /// The reason as a short code, the first column of the log.
    internal var description: String {
        switch self {
        case .affix:
            "affix (D-142)"

        case .britishTranscription:
            "British transcription (D-141)"

        case .malformedRow:
            "malformed row"

        case .namesPlaceOrCompany:
            "place or company (D-99)"

        case .notation(let error):
            Self.reason(for: error)

        case .notedUntagged:
            "untagged with a note (D-140)"

        case .originalIPA(let error):
            "original refused: \(error)"

        case .originalLanguage(let code):
            "original language refused: \(code) (D-151)"

        case .otherAccentOnly:
            "other accents only (A-7)"

        case .otherVarietyOfEnglish:
            "other variety of English (D-100)"

        case .qualifier(let tag):
            "skipped qualifier \(tag) (D-140)"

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
            .notation(.invalid(.unknownSymbol(let symbol))),
            .originalIPA(.disallowedSymbol(let symbol)):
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
