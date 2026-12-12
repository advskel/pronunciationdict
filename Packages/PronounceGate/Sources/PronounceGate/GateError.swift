/// What stops one of the gate's tools before it can give a verdict.
internal enum GateError: Error, Equatable {
    /// A path named on the command line does not exist.
    case missingPath(String)

    /// A file could not be read as what it should be.
    case unreadable(String)

    /// The reason, as a line for the developer.
    internal var text: String {
        switch self {
        case .missingPath(let path):
            "error: no such file or folder: \(path)"

        case .unreadable(let path):
            "error: cannot read \(path)"
        }
    }
}
