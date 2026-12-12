import Foundation

/// A folder of its own for one test, made when the test starts and removed when it ends.
internal struct TemporaryFolder {
    /// The folder's path.
    internal let path: String

    /// Makes a new, empty folder.
    ///
    /// - Throws: An error if the folder cannot be made.
    internal init() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("PronounceGateTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        path = url.path
    }

    /// Writes a text file, making the folders above it.
    ///
    /// - Parameters:
    ///   - text: The file's text.
    ///   - name: The file's path inside the folder.
    /// - Returns: The file's full path.
    /// - Throws: An error if the file cannot be written.
    @discardableResult
    internal func write(_ text: String, to name: String) throws -> String {
        try write(Data(text.utf8), to: name)
    }

    /// Writes a file, making the folders above it.
    ///
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - name: The file's path inside the folder.
    /// - Returns: The file's full path.
    /// - Throws: An error if the file cannot be written.
    @discardableResult
    internal func write(_ data: Data, to name: String) throws -> String {
        let url = URL(fileURLWithPath: path).appendingPathComponent(name)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url)
        return url.path
    }

    /// Removes the folder and everything in it.
    internal func remove() {
        try? FileManager.default.removeItem(atPath: path)
    }
}
