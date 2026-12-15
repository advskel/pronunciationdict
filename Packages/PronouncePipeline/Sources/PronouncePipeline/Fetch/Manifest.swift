import Foundation

/// The source manifest, `data/sources.json`: every source with its files, version, license, and
/// credit (REQ-SRC-1), and the manifest's date (D-97).
internal struct Manifest: Decodable, Equatable {
    /// How many hexadecimal digits a SHA-256 has.
    private static let hashLength = 64

    /// The only scheme a download may use (REQ-SEC-5).
    private static let secureScheme = "https"

    /// The characters a source code may have: it names a folder under `data/raw/` (REQ-IMP-3).
    private static let codeCharacters = Set("abcdefghijklmnopqrstuvwxyz0123456789_")

    /// The date, YYYY-MM-DD, changed whenever the manifest changes; `meta.data_version` copies
    /// it (D-97).
    internal let date: String

    /// The sources, in the manifest's order.
    internal let sources: [ManifestSource]

    /// Reads and checks a manifest.
    ///
    /// - Parameter data: The file's bytes.
    /// - Returns: The manifest.
    /// - Throws: `PipelineError.badManifest` when it is not valid JSON of this shape or breaks a
    ///   rule of REQ-SRC-1.
    internal static func read(_ data: Data) throws(PipelineError) -> Self {
        let manifest: Self
        do {
            manifest = try JSONDecoder().decode(Self.self, from: data)
        } catch {
            throw .badManifest(String(describing: error))
        }
        try manifest.check()
        return manifest
    }

    /// Reads the manifest of a repository.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The manifest.
    /// - Throws: `PipelineError.missingInput` when there is no manifest, or `badManifest`.
    internal static func read(root: URL) throws(PipelineError) -> Self {
        let url = root.appendingPathComponent(PipelineConstants.manifestPath)
        guard let data = FileManager.default.contents(atPath: url.path) else {
            throw .missingInput(PipelineConstants.manifestPath)
        }
        return try read(data)
    }

    /// Whether text is a real date written YYYY-MM-DD.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for a valid date.
    private static func isDate(_ text: String) -> Bool {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        guard let parsed = formatter.date(from: text) else {
            return false
        }
        return formatter.string(from: parsed) == text
    }

    /// Whether text is a plain folder name: small letters, digits, and underscores, as P-SRC's
    /// codes are (R1-39).
    ///
    /// - Parameter code: The code.
    /// - Returns: True for a plain code.
    private static func isPlainCode(_ code: String) -> Bool {
        !code.isEmpty && code.allSatisfy(codeCharacters.contains)
    }

    /// Whether text is an HTTPS address with a host (REQ-SEC-5, R1-39).
    ///
    /// - Parameter text: The text.
    /// - Returns: True for an HTTPS address.
    private static func isSecureAddress(_ text: String) -> Bool {
        guard let url = URL(string: text), let host = url.host() else {
            return false
        }
        return url.scheme == secureScheme && !host.isEmpty
    }

    /// Whether text is a SHA-256 written as 64 small hexadecimal digits.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for a well-formed hash.
    private static func isHash(_ text: String) -> Bool {
        text.count == hashLength && text.allSatisfy { $0.isHexDigit && !$0.isUppercase }
    }

    /// Finds a source by its code.
    ///
    /// - Parameter code: The code.
    /// - Returns: The source.
    /// - Throws: `PipelineError.unknownSource`, naming the codes there are.
    internal func source(_ code: String) throws(PipelineError) -> ManifestSource {
        guard let source = sources.first(where: { $0.code == code }) else {
            throw .unknownSource(code: code, known: sources.map(\.code))
        }
        return source
    }

    /// Checks the rules a decoder cannot: the date's form, unique and plain codes, plain file
    /// names, HTTPS addresses, and well-formed hashes.
    ///
    /// - Throws: `PipelineError.badManifest`, naming the rule broken.
    private func check() throws(PipelineError) {
        guard Self.isDate(date) else {
            throw .badManifest("the date \(date) is not YYYY-MM-DD (D-97)")
        }
        guard Set(sources.map(\.code)).count == sources.count else {
            throw .badManifest("a source code appears twice")
        }
        // A source kept in git, such as the override list, lists no file (D-117, D-123).
        for source in sources {
            guard Self.isPlainCode(source.code) else {
                throw .badManifest(
                    "the code \(source.code) is not a plain folder name of small letters, digits, "
                        + "and underscores")
            }
            for file in source.files {
                guard !file.name.isEmpty, !file.name.contains("/"), !file.name.hasPrefix(".") else {
                    throw .badManifest("\(source.code) has a file name that is not plain")
                }
                guard Self.isSecureAddress(file.url) else {
                    throw .badManifest("\(file.name) is not downloaded over HTTPS")
                }
                guard Self.isHash(file.sha256) else {
                    throw .badManifest("\(file.name) has a SHA-256 that is not 64 hex digits")
                }
            }
        }
    }
}
