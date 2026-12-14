/// Why a zip file cannot be read.
internal enum ZipError: Error, Equatable, CustomStringConvertible {
    /// A record points past the end or has the wrong signature.
    case damaged

    /// The archive has no member of this name.
    case missingMember(String)

    /// The file has no end-of-central-directory record.
    case notAZipFile

    /// A feature this reader does not support, such as ZIP64.
    case unsupported(String)

    /// The reason in plain words.
    internal var description: String {
        switch self {
        case .damaged:
            "the zip file is damaged"

        case .missingMember(let name):
            "the zip file has no \(name)"

        case .notAZipFile:
            "not a zip file"

        case .unsupported(let feature):
            "the zip file uses \(feature), which is not supported"
        }
    }
}
