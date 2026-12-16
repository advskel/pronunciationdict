import Foundation

/// The repository's last commit, read through git, for the gate's check that the data version
/// moved when a pinned input changed (D-212).
///
/// A test sees only the working files. What they were at the last commit is the one thing it
/// needs from outside, and git has it.
internal enum LastCommit {
    /// What git answered.
    internal enum Answer: Equatable {
        /// The last commit has no such file.
        case absent

        /// The file as the last commit has it.
        case file(Data)

        /// There is no last commit to read: git is missing, or the folder is in no repository.
        case noCommit
    }

    /// Where the search path's `git` is run from.
    private static let environmentTool = "/usr/bin/env"

    /// A file as the last commit has it.
    ///
    /// - Parameters:
    ///   - path: The file's path from the repository's root.
    ///   - repository: The repository's folder, or a folder inside it.
    /// - Returns: The file's bytes, or why there are none.
    internal static func file(_ path: String, in repository: URL) -> Answer {
        guard git(["rev-parse", "--verify", "--quiet", "HEAD"], in: repository) != nil else {
            return .noCommit
        }
        return git(["show", "HEAD:\(path)"], in: repository).map(Answer.file) ?? .absent
    }

    /// Runs git and waits for it.
    ///
    /// - Parameters:
    ///   - arguments: The arguments after `git`.
    ///   - folder: The folder to run it in.
    /// - Returns: What it printed, or nil when it failed or could not be started.
    private static func git(_ arguments: [String], in folder: URL) -> Data? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: environmentTool)
        process.arguments = ["git", "-C", folder.path] + arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return nil
        }
        let printed = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return process.terminationStatus == 0 ? printed : nil
    }
}
