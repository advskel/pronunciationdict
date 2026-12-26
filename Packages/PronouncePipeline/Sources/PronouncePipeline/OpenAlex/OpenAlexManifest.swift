/// OpenAlex's own list of its author files.
internal struct OpenAlexManifest: Decodable, Sendable {
    /// One file.
    internal struct File: Decodable, Sendable {
        /// The bucket's address, as OpenAlex writes it.
        private static let bucket = "s3://openalex/"

        /// The same place by HTTPS.
        private static let address = "https://openalex.s3.amazonaws.com/"

        /// The file's address.
        internal let url: String

        /// The address to download from.
        internal var webAddress: String { url.replacing(Self.bucket, with: Self.address) }
    }

    /// The snapshot's date.
    internal let date: String

    /// The files.
    internal let files: [File]
}
