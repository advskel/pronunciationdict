/// The values of `docs/spec/00-parameters.md` that PronounceFlow uses, each cited by its ID
/// (REQ-ARCH-6), and the fixed names of `06` it needs.
internal enum FlowConstants {
    /// P-SRCH-1: the pause after the last keystroke before suggestions are computed.
    internal static let suggestionPause = Duration.milliseconds(100)

    /// P-SRCH-2: the most suggestions shown.
    internal static let suggestionCount = 8

    /// P-CAT-7: the meanings of one kind a card names before its "more" button (REQ-UI-10).
    internal static let meaningsShown = 3

    /// P-UI-2: the other American English sounds a card lists before its "more" button (REQ-UI-11).
    internal static let otherSoundsShown = 4

    /// P-UI-6: the rate of the slowest speech, the end of the system's scale from 0 to 1 (D-539).
    ///
    /// The scale has steps and is flat at its slow end: a word takes 1.8 times as long at 0 as at
    /// 0.5, 1.5 times at 0.1, and 1.2 times from 0.3 to 0.35.
    internal static let slowestSpeechRate: Float = 0

    /// P-UI-6: the rate of slow speech.
    internal static let slowSpeechRate: Float = 0.1

    /// P-UI-6: the rate of normal speech, a step or two below the system's default.
    internal static let normalSpeechRate: Float = 0.32

    /// P-UI-6: the rate of fast speech, the system's default.
    internal static let fastSpeechRate: Float = 0.5

    /// REQ-USR-5: the name under which the speed is kept in `UserDefaults`.
    internal static let speechSpeedSetting = "speechSpeed"

    /// REQ-UI-13, D-159: the address an article's title follows.
    internal static let wikipediaArticleBase = "https://en.wikipedia.org/wiki/"

    /// P-SRCH-14: the most full-text matches read of a submitted query (REQ-FLOW-5, D-521).
    internal static let fullTextMatchesRead = 500

    /// P-SRCH-10: the search keys read at once while the key list loads (REQ-READ-2, D-276).
    internal static let keyListPageSize = 4_096

    /// D-250: the repository, which About links to (REQ-UI-20).
    internal static let repository = "https://github.com/advskel/pronunciationdict"

    /// D-250: the privacy policy, which About links to (REQ-PRIV-4).
    internal static let privacyPolicy =
        "https://github.com/advskel/pronunciationdict/blob/main/PRIVACY.md"

    /// D-250: the latest release, with the dictionary attached, where Data sources says to
    /// download it (REQ-LIC-3, REQ-UI-19).
    internal static let dictionaryDownload =
        "https://github.com/advskel/pronunciationdict/releases/latest"

    /// D-281: the text of CC BY-SA 4.0, which Data sources' sentence about the dictionary's
    /// license links to (REQ-UI-19).
    internal static let ccBySADeed = "https://creativecommons.org/licenses/by-sa/4.0/"

    /// D-257: the code of the license CC BY-SA 4.0, as the `source` table stores it (D-117).
    internal static let ccBySALicense = "CC-BY-SA-4.0"

    /// D-257: the code of the Apache License 2.0.
    internal static let apacheLicense = "Apache-2.0"

    /// O-252: the word whose card the screen draws once, hidden, after the dictionary opens, so
    /// the first search does not pay for the first drawing of a card; an override line keeps it
    /// in every dictionary (D-184).
    internal static let warmUpWord = "the"

    /// D-257: the code of the BSD 2-Clause License.
    internal static let bsdLicense = "BSD-2-Clause"

    /// D-257: the code of CC0 1.0, the license of Wikidata and OpenAlex (`09` §2, R8-39).
    internal static let ccZeroLicense = "CC0-1.0"
}
