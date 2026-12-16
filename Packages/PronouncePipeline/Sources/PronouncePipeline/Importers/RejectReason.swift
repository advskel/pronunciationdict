import PronounceKit

/// Why a row was rejected or skipped (REQ-IMP-2), so M7's report can count rows by reason and by
/// unreadable symbol (REQ-OUT-2).
internal enum RejectReason: Error, Equatable, CustomStringConvertible {
    /// Wiktionary gives the entry as an affix, which is skipped (D-142).
    case affix

    /// A bold term holds markup that cannot be read as plain text (D-156).
    case boldMarkup

    /// A Wikipedia template is marked British only (`05` §3).
    case britishOnly

    /// The pronunciation is written for British English (D-141).
    case britishTranscription

    /// The page is a disambiguation page, which is skipped (D-167).
    case disambiguationPage

    /// An `{{IPA}}` template has a free-text label other than "locally" (D-162).
    case freeTextLabel(String)

    /// The row does not have the shape its format requires.
    case malformedRow

    /// AmEPD marks the row as a place or a company (D-99).
    case namesPlaceOrCompany

    /// No bold term comes before the template (`05` §3).
    case noBoldTerm

    /// A Say How? or VOA row gives no respelling (`05` §3).
    case noRespelling

    /// The notation reader refused the pronunciation (`03` §3).
    case notation(NotationError)

    /// An untagged pronunciation carries a note, so it is not untagged (D-140).
    case notedUntagged

    /// The lead holds no pronunciation template.
    case noTemplate

    /// No candidate of the bold terms fits the pronunciation (REQ-IMP-4).
    case nothingFits

    /// The original-language pronunciation breaks `03` §6 (D-151).
    case originalIPA(OriginalIPAError)

    /// The original language is refused: its code, as written (D-151).
    case originalLanguage(String)

    /// Every pronunciation of the entry is tagged only for another accent (A-7, D-140).
    case otherAccentOnly

    /// An `{{IPA}}` template is for another English region without a local label (D-162).
    case otherEnglishRegion(String)

    /// An `{{IPA}}` template is for another language, which is not read (D-162).
    case otherLanguage(String)

    /// AmEPD marks the row only for varieties of English other than American (D-100).
    case otherVarietyOfEnglish

    /// A qualifier skips the pronunciation: the qualifier (D-140).
    case qualifier(String)

    /// The record would break a rule of `04` (REQ-REC-1).
    case record(RecordError)

    /// A tag the source's rules do not map: the tag.
    case unknownTag(String)

    /// A Say How? or VOA name that D-176 cannot read, such as one with a parenthesis.
    case unreadableName

    /// The reason as a short code, the first column of the log.
    internal var description: String {
        switch self {
        case .affix:
            "affix (D-142)"

        case .boldMarkup:
            "bold term with markup (D-156)"

        case .britishOnly:
            "British only (`05` §3)"

        case .disambiguationPage:
            "disambiguation page (D-167)"

        case .freeTextLabel(let label):
            "free-text label \(label) (D-162)"

        case .noBoldTerm:
            "no bold term before the template"

        case .noRespelling:
            "no respelling"

        case .noTemplate:
            "no pronunciation template in the lead"

        case .nothingFits:
            "no part of the name fits (REQ-IMP-4)"

        case .otherEnglishRegion(let region):
            "another English region, \(region) (D-162)"

        case .otherLanguage(let language):
            "another language, \(language) (D-162)"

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

        case .unreadableName:
            "name not read (D-176)"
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

        case .partialPronunciation:
            "partial pronunciation (D-161)"

        case .invalid(let ipaError):
            "invalid pronunciation: \(ipaError)"

        default:
            "unreadable notation: \(error)"
        }
    }
}
