import Foundation
import PronounceStore

/// Writes a dictionary file beside its target, checks it, and only then moves it into place, so
/// a failure leaves the old file where it was (REQ-OUT-1, REQ-PIPE-3).
internal struct DictionaryBuilder {
    /// The largest file the check accepts (P-DEV-5).
    internal let sizeLimit: Int

    /// Builds a dictionary file.
    ///
    /// - Parameters:
    ///   - contents: What it holds.
    ///   - target: Where it goes.
    /// - Returns: The file's size in bytes.
    /// - Throws: `PipelineError.writeFailed` when it cannot be written or moved, `.badManifest`
    ///   when a pronunciation's source has no manifest entry (D-117), and
    ///   `.checkFailed` when the written file breaks a rule of REQ-OUT-1 or is too large.
    internal func build(_ contents: DictionaryContents, to target: URL) throws(PipelineError)
        -> Int
    {
        let manager = FileManager.default
        let folder = target.deletingLastPathComponent()
        let temporary = folder.appendingPathComponent(".\(target.lastPathComponent).new")
        do {
            try manager.createDirectory(at: folder, withIntermediateDirectories: true)
            if manager.fileExists(atPath: temporary.path) {
                try manager.removeItem(at: temporary)
            }
        } catch {
            throw .writeFailed(path: temporary.path, reason: error.localizedDescription)
        }
        defer {
            try? manager.removeItem(at: temporary)
        }
        do {
            try DictionaryWriter.write(contents, to: temporary)
        } catch .unknownSource(let code) {
            throw .badManifest(
                "\(code) gives pronunciations but has no entry to credit it in the source table "
                    + "(D-117)")
        } catch {
            throw .writeFailed(path: target.path, reason: "\(error)")
        }
        var problems: [String]
        do {
            problems = try DictionaryCheck.problems(in: temporary)
        } catch {
            problems = ["the file cannot be read back: \(error)"]
        }
        let size = (try? manager.attributesOfItem(atPath: temporary.path)[.size] as? Int) ?? 0
        if size > sizeLimit {
            problems.append("the file has \(size) bytes, more than P-DEV-5's \(sizeLimit)")
        }
        guard problems.isEmpty else {
            throw .checkFailed(problems)
        }
        do {
            if manager.fileExists(atPath: target.path) {
                _ = try manager.replaceItemAt(target, withItemAt: temporary)
            } else {
                try manager.moveItem(at: temporary, to: target)
            }
        } catch {
            throw .writeFailed(path: target.path, reason: error.localizedDescription)
        }
        return size
    }
}
