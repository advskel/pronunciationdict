import PronounceKit

/// Why the writer refuses its input or fails (`04` §3).
public enum DictionaryWriteError: Error, Sendable, Hashable {
    /// SQLite failed while writing; it carries its message.
    case database(String)

    /// Two sources of one rank, which would leave their order to the input's (REQ-DB-7, P-SRC,
    /// R1-11); it carries the rank.
    case duplicateRank(Int)

    /// A source code given twice in the source list.
    case duplicateSource(SourceCode)

    /// The data version is empty (REQ-DB-2).
    case emptyDataVersion

    /// A file is already at the path; it carries the path. The writer never writes over one.
    case fileExists(String)

    /// An entry has no key, or an empty one (REQ-DB-4, REQ-KEY-2); it carries the spelling.
    case missingKey(String)

    /// A popularity outside P-SRCH-7; it carries the key.
    case popularityOutOfRange(String)

    /// The `search_key` rows are not exactly the distinct keys of the entries (REQ-DB-5); it
    /// carries one key that breaks the rule.
    case searchKeysDoNotMatch(String)

    /// Two entries have the same `sort` (REQ-DB-4); it carries the value.
    case sortGivenTwice(Int)

    /// A pronunciation cites a source the source list lacks.
    case unknownSource(SourceCode)
}
