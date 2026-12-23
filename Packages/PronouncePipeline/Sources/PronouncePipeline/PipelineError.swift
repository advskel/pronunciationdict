/// Why a command failed, in plain words (REQ-PIPE-3).
///
/// The tool prints the description and exits with a non-zero status.
internal enum PipelineError: Error, Equatable, CustomStringConvertible {
    /// A chunk of AI answers cannot be made or checked as `08` §2 says: why.
    case badChunk(String)

    /// The manifest cannot be read or breaks a rule of REQ-SRC-1: why.
    case badManifest(String)

    /// A built dictionary failed its check (REQ-OUT-1): the problems found.
    case checkFailed([String])

    /// A download failed: the address and why.
    case downloadFailed(url: String, reason: String)

    /// A downloaded file's SHA-256 is not the manifest's (REQ-SEC-5): the file, the hash
    /// expected, and the hash found.
    case hashMismatch(file: String, expected: String, found: String)

    /// A line of a file of records breaks a rule (REQ-REC-1, REQ-IMP-2): the file, the line's
    /// number, and why.
    case invalidRecord(file: String, line: Int, reason: String)

    /// The merge met a record or an entry that breaks a rule: its spelling and why.
    case mergeFailed(spelling: String, reason: String)

    /// A file the command needs is missing: its path.
    case missingInput(String)

    /// A source that has no importer: its code.
    case noImporter(String)

    /// No build has written a report yet.
    case noReport

    /// The private references cannot be used as REQ-EVAL-7 says: why.
    case referenceRefused(String)

    /// The server asked to wait (HTTP 429 or 503): the address, and the seconds its
    /// `Retry-After` asked for, if it gave them (D-155).
    case serverBusy(url: String, retryAfter: Int?)

    /// No source of the manifest has this code: the code and the codes there are.
    case unknownSource(code: String, known: [String])

    /// A record's source is not one that P-SRC ranks, so the merge cannot place it: the code
    /// and P-SRC's codes (R1-50).
    case unrankedSource(code: String, known: [String])

    /// A source file cannot be read as its format says: the file and why.
    case unreadableFile(file: String, reason: String)

    /// A file could not be written: its path and why.
    case writeFailed(path: String, reason: String)

    /// How many problems of a failed check the message names.
    private static let problemsShown = 10

    /// The message the tool prints.
    internal var description: String {
        switch self {
        case .badManifest(let reason):
            "the manifest is not valid: \(reason)"

        case .downloadFailed(let url, let reason):
            "could not download \(url): \(reason)"

        case .hashMismatch(let file, let expected, let found):
            "\(file) does not match the manifest: SHA-256 \(found), expected \(expected). "
                + "Nothing was saved."

        case .serverBusy(let url, _):
            "the server at \(url) asked to wait, and kept asking"

        case .checkFailed(let problems):
            "the built dictionary failed its check, so the old one was kept: "
                + problems.prefix(Self.problemsShown).joined(separator: "; ")
                + (problems.count > Self.problemsShown ? " (\(problems.count) problems)" : "")

        case .invalidRecord(let file, let line, let reason):
            "\(file), line \(line): \(reason)"

        case .noReport:
            "there is no report yet. Run `pronounce-pipeline build` first."

        case .missingInput(let path):
            path.hasPrefix(PipelineConstants.rawFolder)
                ? "\(path) is missing. Run `pronounce-pipeline fetch` first."
                : "\(path) is missing."

        case .noImporter(let code):
            "\(code) has no importer yet."

        case .badChunk(let reason), .referenceRefused(let reason):
            reason

        case .unknownSource(let code, let known):
            "no source is called \(code). The manifest has: \(known.joined(separator: ", "))."

        case .unrankedSource(let code, let known):
            "the merge has no rank for the source \(code). P-SRC "
                + "(docs/spec/00-parameters.md) has: \(known.joined(separator: ", "))."

        case .unreadableFile(let file, let reason):
            "cannot read \(file): \(reason)"

        case .mergeFailed(let spelling, let reason):
            "could not merge \(spelling): \(reason)"

        case .writeFailed(let path, let reason):
            "could not write \(path): \(reason)"
        }
    }
}
