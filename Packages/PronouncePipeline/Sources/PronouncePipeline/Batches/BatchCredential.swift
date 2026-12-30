/// What shows the server whose account pays, never written or printed (REQ-GEN-16, REQ-SEC-1).
internal enum BatchCredential: Equatable, Sendable {
    /// An API key.
    case key(String)

    /// The token of a browser sign-in.
    case token(String)

    /// The headers that a request carries for it.
    internal var headers: [String: String] {
        switch self {
        case .key(let key):
            ["x-api-key": key]

        case .token(let token):
            [
                "Authorization": "Bearer \(token)",
                "anthropic-beta": PipelineConstants.batchSignInFeature,
            ]
        }
    }
}
