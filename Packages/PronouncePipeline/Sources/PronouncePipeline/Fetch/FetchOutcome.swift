/// What `fetch` did with one file (`05` §1).
internal enum FetchOutcome: Equatable, CustomStringConvertible {
    /// It was downloaded, matched the manifest, and was saved: its path.
    case downloaded(String)

    /// A crawled snapshot is missing or not the pinned one, and cannot be downloaded again: its
    /// path (D-155).
    case missingSnapshot(String)

    /// It was already there and matched the manifest, so it was not downloaded: its path.
    case skipped(String)

    /// One line for the tool to print.
    internal var description: String {
        switch self {
        case .downloaded(let path):
            "downloaded \(path)"

        case .skipped(let path):
            "\(path) already matches; skipped"

        case .missingSnapshot(let path):
            "\(path) is missing or not the pinned snapshot: restore it from iCloud Drive, "
                + "or crawl a new one with `pronounce-pipeline fetch wikipedia --crawl` (D-155)"
        }
    }
}
