import Foundation

/// The source manifest, `data/sources.json`: every source with its files, version, license, and
/// credit (REQ-SRC-1), and the manifest's date (D-97).
internal struct Manifest: Decodable, Equatable {
    /// How many hexadecimal digits a SHA-256 has.
    private static let hashLength = 64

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

    /// Checks the rules a decoder cannot: the date's form, unique codes, at least one file each,
    /// plain file names, and well-formed hashes.
    ///
    /// - Throws: `PipelineError.badManifest`, naming the rule broken.
    private func check() throws(PipelineError) {
        guard Self.isDate(date) else {
            throw .badManifest("the date \(date) is not YYYY-MM-DD (D-97)")
        }
        guard Set(sources.map(\.code)).count == sources.count else {
            throw .badManifest("a source code appears twice")
        }
        for source in sources {
            guard !source.files.isEmpty else {
                throw .badManifest("\(source.code) lists no file")
            }
            for file in source.files {
                guard !file.name.isEmpty, !file.name.contains("/"), !file.name.hasPrefix(".") else {
                    throw .badManifest("\(source.code) has a file name that is not plain")
                }
                guard Self.isHash(file.sha256) else {
                    throw .badManifest("\(file.name) has a SHA-256 that is not 64 hex digits")
                }
            }
        }
    }
}
