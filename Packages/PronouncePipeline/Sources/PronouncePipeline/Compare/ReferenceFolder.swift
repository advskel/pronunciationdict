import Foundation

/// The owner's private folder of references, each with its table beside it (REQ-EVAL-7, D-434,
/// D-445).
internal struct ReferenceFolder {
    /// What a repository's folder holds.
    private static let gitFolder = ".git"

    /// The folder.
    internal let url: URL

    /// Opens the folder.
    ///
    /// - Parameters:
    ///   - url: The folder.
    ///   - root: The repository's folder.
    /// - Throws: `PipelineError.referenceRefused` when it is no folder, or stands inside this
    ///   repository, a worktree of it, or any other repository, whatever link or letter case
    ///   leads there.
    internal init(url: URL, root: URL) throws(PipelineError) {
        let folder = url.resolvingSymlinksInPath().standardizedFileURL
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isFolder),
            isFolder.boolValue
        else {
            throw .referenceRefused("There is no folder \(url.path).")
        }
        let repository = Self.identity(of: root.resolvingSymlinksInPath())
        var ancestor = folder
        while true {
            let marker = ancestor.appendingPathComponent(Self.gitFolder).path
            if Self.identity(of: ancestor) == repository
                || FileManager.default.fileExists(atPath: marker)
            {
                throw .referenceRefused(
                    "The references may not stand inside a repository: \(url.path) (REQ-EVAL-7).")
            }
            guard ancestor.pathComponents.count > 1 else {
                break
            }
            ancestor.deleteLastPathComponent()
        }
        self.url = folder
    }

    /// What tells one folder from every other, whatever its path is written as.
    ///
    /// - Parameter url: The folder.
    /// - Returns: Its volume's and its own number, or nil when it does not exist.
    private static func identity(of url: URL) -> String? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        guard let volume = attributes?[.systemNumber] as? Int,
            let number = attributes?[.systemFileNumber] as? Int
        else {
            return nil
        }
        return "\(volume) \(number)"
    }

    /// Reads both references by their tables.
    ///
    /// - Returns: Each reference's rows, and every line of its file but the comments' and empty
    ///   ones, for `RepositoryLeaks`.
    /// - Throws: `PipelineError` when a table or a reference is missing or cannot be read.
    internal func references() throws(PipelineError) -> [ReferencePlace: ReferenceFile] {
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? [])
            .filter { $0.hasSuffix(PipelineConstants.referenceTableSuffix) }
            .sorted { $0.precedesInCodePoints($1) }
        var references: [ReferencePlace: ReferenceFile] = [:]
        for name in names {
            let table = try ReferenceTable(text: try text(of: name), path: name)
            guard references[table.place] == nil else {
                throw .referenceRefused("Two tables are for the \(table.place.name) reference.")
            }
            references[table.place] = ReferenceFile(
                text: try text(of: table.file), table: table)
        }
        for place in ReferencePlace.allCases where references[place] == nil {
            throw .missingInput(
                "\(url.path)/<name>\(PipelineConstants.referenceTableSuffix) for the "
                    + "\(place.name) reference")
        }
        return references
    }

    /// Writes a file into the folder, which only its owner can read, whole or not at all.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - name: Its name.
    /// - Throws: `PipelineError.writeFailed` when it cannot be written.
    internal func write(_ text: String, to name: String) throws(PipelineError) {
        let part = url.appendingPathComponent(name + ".part")
        try? FileManager.default.removeItem(at: part)
        let isWritten = FileManager.default.createFile(
            atPath: part.path,
            contents: Data(text.utf8),
            attributes: [.posixPermissions: PipelineConstants.privateFileMode]
        )
        guard isWritten else {
            throw .writeFailed(path: part.path, reason: "it cannot be made")
        }
        let file = url.appendingPathComponent(name)
        // Removed first: a file moved over another would take that one's mode.
        try? FileManager.default.removeItem(at: file)
        try SafeFile.move(part, to: file)
    }

    /// Reads a file of the folder.
    ///
    /// - Parameter name: Its name.
    /// - Returns: Its text.
    /// - Throws: `PipelineError` when it is missing or not UTF-8.
    private func text(of name: String) throws(PipelineError) -> String {
        let path = url.appendingPathComponent(name).path
        guard let data = FileManager.default.contents(atPath: path) else {
            throw .missingInput(path)
        }
        guard let text = String(data: data, encoding: .utf8) else {
            throw .unreadableFile(file: path, reason: "not UTF-8")
        }
        return text
    }
}
