import Foundation

/// The source manifest, `data/sources.json`: every source with its files, version, license, and
/// credit (REQ-SRC-1), and the manifest's date and revision, which make the data version (D-97,
/// D-212).
internal struct Manifest: Decodable, Equatable {
    /// How many hexadecimal digits a SHA-256 has.
    private static let hashLength = 64

    /// The only scheme a download may use (REQ-SEC-5).
    private static let secureScheme = "https"

    /// The characters a source code may have: it names a folder under `data/raw/` (REQ-IMP-3).
    private static let codeCharacters = Set("abcdefghijklmnopqrstuvwxyz0123456789_")

    /// The fewest a revision can be: the second change of a day (D-212).
    private static let firstRevision = 2

    /// What stands between the date and the revision in a data version (D-212).
    private static let revisionSeparator = "."

    /// The date, YYYY-MM-DD, changed whenever the manifest, the override list, or the drop list
    /// changes (D-97, D-183, D-188).
    internal let date: String

    /// The number of the change on that date, set by hand with it: none for the first change of
    /// a day, 2 for the second (D-212).
    internal let revision: Int?

    /// The sources, in the manifest's order.
    internal let sources: [ManifestSource]

    /// The data version, which `meta.data_version` copies (REQ-DB-2): the date, or the date, a
    /// period, and the revision, as in `2026-12-16.2` (D-212).
    internal var dataVersion: String {
        revision.map { date + Self.revisionSeparator + String($0) } ?? date
    }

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

    /// Checks the rules a decoder cannot: the date's form, a revision of 2 or more, unique and
    /// plain codes, plain file names, HTTPS addresses, and well-formed hashes.
    ///
    /// - Throws: `PipelineError.badManifest`, naming the rule broken.
    private func check() throws(PipelineError) {
        guard Self.isDate(date) else {
            throw .badManifest("the date \(date) is not YYYY-MM-DD (D-97)")
        }
        if let revision, revision < Self.firstRevision {
            throw .badManifest(
                "the revision \(revision) is not 2 or more; the first change of a day has none "
                    + "(D-212)")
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
