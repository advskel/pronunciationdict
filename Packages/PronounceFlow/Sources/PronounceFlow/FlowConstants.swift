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
}
