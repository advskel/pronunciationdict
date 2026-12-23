/// A meaning that an answer adds, since most readers would look for it (REQ-REV-6).
internal struct ReviewAddition: Codable, Hashable, Sendable {
    /// The code of its kind.
    internal let kind: String

    /// Its description; none only for a `fiction` meaning, which has its series.
    internal let detail: String?

    /// Its series, for a `fiction` meaning.
    internal let series: String?

    /// Its American IPA.
    internal let ipa: String
}
