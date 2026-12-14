/// What `fetch` did with one file (`05` §1).
internal enum FetchOutcome: Equatable, CustomStringConvertible {
    /// It was downloaded, matched the manifest, and was saved: its path.
    case downloaded(String)

    /// It was already there and matched the manifest, so it was not downloaded: its path.
    case skipped(String)

    /// One line for the tool to print.
    internal var description: String {
        switch self {
        case .downloaded(let path):
            "downloaded \(path)"

        case .skipped(let path):
            "\(path) already matches; skipped"
        }
    }
}
