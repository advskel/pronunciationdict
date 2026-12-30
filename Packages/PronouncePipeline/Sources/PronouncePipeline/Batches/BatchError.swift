/// Why a request about a batch failed (REQ-GEN-16).
internal enum BatchError: Error, Equatable {
    /// The server refused it, and would again: a wrong request, no credits left, or no sign-in.
    case refused(String)

    /// The server was not reached, was busy, or failed, so that nobody knows what it did.
    case unclear(String)

    /// What went wrong.
    internal var reason: String {
        switch self {
        case .refused(let reason), .unclear(let reason):
            reason
        }
    }
}
