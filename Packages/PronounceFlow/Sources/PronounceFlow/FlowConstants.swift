import PronounceKit

/// The values of `docs/spec/00-parameters.md` that PronounceFlow uses, each cited by its ID
/// (REQ-ARCH-6), and the fixed names of `06` it needs.
internal enum FlowConstants {
    /// P-FB-1: the longest query, in characters, which is also the most the search field takes
    /// (REQ-FLOW-2).
    internal static let longestQuery = 64

    /// P-SRCH-1: the pause after the last keystroke before suggestions are computed.
    internal static let suggestionPause = Duration.milliseconds(100)

    /// P-SRCH-2: the most suggestions shown.
    internal static let suggestionCount = 8

    /// P-SRC: Wikipedia, whose references are articles' titles (REQ-DB-10).
    internal static let wikipedia = SourceCode(rawValue: "wikipedia")

    /// REQ-UI-13, D-159: the address an article's title follows.
    internal static let wikipediaArticleBase = "https://en.wikipedia.org/wiki/"

    /// P-SRCH-6: the most "Did you mean" words shown.
    internal static let didYouMeanCount = 3

    /// P-WF-2: the fewest letters of a part of a compound, for reading the parts' popularity
    /// when the key list did not load.
    internal static let shortestCompoundPart = 3

    /// D-250: the repository, which About links to (REQ-UI-20).
    internal static let repository = "https://github.com/advskel/pronunciation-dict"

    /// D-250: the privacy policy, which About links to (REQ-PRIV-4).
    internal static let privacyPolicy =
        "https://github.com/advskel/pronunciation-dict/blob/main/PRIVACY.md"

    /// D-250: the latest release, with the dictionary attached, where Data sources says to
    /// download it (REQ-LIC-3, REQ-UI-19).
    internal static let dictionaryDownload =
        "https://github.com/advskel/pronunciation-dict/releases/latest"

    /// D-257: the code of the license CC BY-SA 4.0, as the `source` table stores it (D-117).
    internal static let ccBySALicense = "CC-BY-SA-4.0"

    /// D-257: the code of the Apache License 2.0.
    internal static let apacheLicense = "Apache-2.0"

    /// D-257: the code of the BSD 2-Clause License.
    internal static let bsdLicense = "BSD-2-Clause"
}
