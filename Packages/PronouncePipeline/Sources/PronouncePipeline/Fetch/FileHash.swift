import CryptoKit
import Foundation

/// The SHA-256 of a file, read in chunks so that a file of gigabytes is never held whole in
/// memory (REQ-SRC-1, REQ-SEC-5, D-139).
internal enum FileHash {
    /// How many bytes are read at a time.
    private static let chunkSize = 8 << 20

    /// The SHA-256 of a file, as 64 small hexadecimal digits.
    ///
    /// - Parameter url: The file.
    /// - Returns: The hash, or nil when the file cannot be read.
    internal static func sha256(of url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else {
            return nil
        }
        defer {
            try? handle.close()
        }
        var hasher = SHA256()
        while true {
            let chunk: Data
            do {
                chunk = try handle.read(upToCount: chunkSize) ?? Data()
            } catch {
                return nil
            }
            if chunk.isEmpty {
                break
            }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
