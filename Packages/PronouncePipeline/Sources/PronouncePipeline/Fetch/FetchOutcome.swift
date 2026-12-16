/// What `fetch` did with one file (`05` §1).
internal enum FetchOutcome: Equatable, CustomStringConvertible {
    /// It was downloaded, matched the manifest, and was saved: its path.
    case downloaded(String)

    /// A snapshot, Wikipedia's crawl or one of M1's archives, is missing or not the pinned one,
    /// and cannot be downloaded again: its path (D-155, D-170).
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
            "\(path) is missing or not the pinned snapshot: restore it from iCloud Drive "
                + "(D-155, D-170); Wikipedia's can also be crawled again with "
                + "`pronounce-pipeline fetch wikipedia --crawl`"
        }
    }
}
