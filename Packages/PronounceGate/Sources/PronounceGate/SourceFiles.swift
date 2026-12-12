internal import Foundation

/// Finds the Swift files the gate's tools read.
internal enum SourceFiles {
    /// The folders that hold build output, not this repository's code.
    private static let skippedFolders: Set<String> = [".build", ".swiftpm", "DerivedData"]

    /// Lists the Swift files at or under some paths.
    ///
    /// - Parameter paths: Files and folders.
    /// - Returns: The path of every Swift file, sorted, with build folders left out.
    /// - Throws: `GateError.missingPath` if a path does not exist.
    internal static func swiftFiles(under paths: [String]) throws(GateError) -> [String] {
        var files: [String] = []
        for path in paths {
            var isFolder: ObjCBool = false
            guard FileManager.default.fileExists(atPath: path, isDirectory: &isFolder) else {
                throw GateError.missingPath(path)
            }
            if isFolder.boolValue {
                files += swiftFiles(inFolder: path)
            } else {
                files.append(path)
            }
        }
        return files.sorted()
    }

    /// Whether a file is in a folder of build output.
    ///
    /// - Parameter path: The file's path.
    /// - Returns: `true` if one of the folders above the file holds build output.
    private static func isBuildOutput(_ path: String) -> Bool {
        !skippedFolders.isDisjoint(with: path.split(separator: "/").map(String.init))
    }

    /// Lists the Swift files under one folder.
    ///
    /// - Parameter folder: The folder's path.
    /// - Returns: The path of every Swift file under it, with build folders left out.
    private static func swiftFiles(inFolder folder: String) -> [String] {
        let root = URL(fileURLWithPath: folder)
        let found = FileManager.default.enumerator(atPath: folder)?.compactMap { $0 as? String }
        return (found ?? [])
            .filter { $0.hasSuffix(".swift") && !isBuildOutput($0) }
            .map { root.appendingPathComponent($0).relativePath }
    }
}
