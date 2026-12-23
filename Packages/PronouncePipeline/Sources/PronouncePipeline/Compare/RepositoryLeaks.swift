import Foundation

/// Looks for lines of a private reference in the files git tracks (REQ-EVAL-7, D-434, `09` §2).
///
/// The references are not in the repository, so no test of the gate can look for them: `compare`
/// does, each time it runs.
internal enum RepositoryLeaks {
    /// Where the search path's `git` is run from.
    private static let environmentTool = "/usr/bin/env"

    /// The byte that ends a line.
    private static let newline = UInt8(ascii: "\n")

    /// The byte between a headword and its pronunciations.
    private static let tab = UInt8(ascii: "\t")

    /// The tracked files, and how many lines of a reference each holds.
    ///
    /// - Parameters:
    ///   - lines: The references' lines.
    ///   - root: The repository's folder.
    /// - Returns: How many files were read, and the count of each file that holds a line.
    /// - Throws: `PipelineError.unreadableFile` when git cannot list the files.
    internal static func find(_ lines: Set<String>, in root: URL) throws(PipelineError)
        -> (files: Int, found: [String: Int])
    {
        let names = try trackedFiles(in: root)
        var files = 0
        var found: [String: Int] = [:]
        for name in names {
            guard
                let data = try? Data(
                    contentsOf: root.appendingPathComponent(name), options: .mappedIfSafe)
            else {
                // A file deleted and not committed yet, or a link to a folder.
                continue
            }
            files += 1
            let count = count(of: lines, in: data)
            if count > 0 {
                found[name] = count
            }
        }
        return (files, found)
    }

    /// How many lines of a file hold a line of a reference, alone or among other fields.
    ///
    /// - Parameters:
    ///   - lines: The references' lines, each two fields.
    ///   - data: The file's bytes.
    /// - Returns: The count.
    internal static func count(of lines: Set<String>, in data: Data) -> Int {
        data.split(separator: newline).count { line in
            guard line.contains(tab) else {
                return false
            }
            // The bytes of a database are no UTF-8; what cannot be read is no reference's line.
            let fields = (String(bytes: line, encoding: .utf8) ?? "")
                .split(separator: "\t", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            return zip(fields, fields.dropFirst()).contains { lines.contains($0 + "\t" + $1) }
        }
    }

    /// The paths of the files git tracks.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The paths from it.
    /// - Throws: `PipelineError.unreadableFile` when git fails.
    private static func trackedFiles(in root: URL) throws(PipelineError) -> [String] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: environmentTool)
        process.arguments = ["git", "-C", root.path, "ls-files", "-z"]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            throw .unreadableFile(file: root.path, reason: "git cannot be run")
        }
        let printed = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0, let text = String(data: printed, encoding: .utf8)
        else {
            throw .unreadableFile(file: root.path, reason: "git cannot list its files")
        }
        return text.split(separator: "\0").map(String.init)
    }
}
