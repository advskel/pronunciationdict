/// One source of the manifest (REQ-SRC-1): a pronunciation source of P-SRC or a list that carries
/// no pronunciations (`05` §2).
internal struct ManifestSource: Decodable, Equatable {
    /// The code, which names its folder under `data/raw/` (P-SRC).
    internal let code: String

    /// The name shown on the data sources screen.
    internal let name: String

    /// Where the source is found.
    internal let url: String

    /// Its version: a commit, a dump date, or a retrieval date (REQ-SRC-1).
    internal let version: String

    /// Its license (`09` §2).
    internal let license: String

    /// Its credit line (REQ-LIC-4).
    internal let credit: String

    /// Its files.
    internal let files: [ManifestFile]
}
