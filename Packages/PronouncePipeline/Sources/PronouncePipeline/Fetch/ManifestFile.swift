/// One file of a source in the manifest, with the hash `fetch` checks (REQ-SRC-1, REQ-SEC-5).
internal struct ManifestFile: Decodable, Equatable {
    /// The file's name in the source's folder under `data/raw/`.
    internal let name: String

    /// Where it is downloaded from.
    internal let url: String

    /// Its SHA-256, as 64 small hexadecimal digits.
    internal let sha256: String
}
