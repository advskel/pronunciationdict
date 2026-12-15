import Foundation
import PronounceStore

/// Writes a dictionary file beside its target, checks it, and only then moves it into place, so
/// a failure leaves the old file where it was (REQ-OUT-1, REQ-PIPE-3).
internal struct DictionaryBuilder {
    /// The largest file the check accepts (P-DEV-5).
    internal let sizeLimit: Int

    /// The whole-file check of the written file (REQ-OUT-1, D-120): the problems it finds.
    ///
    /// It is `PronounceStore`'s check; a test puts its own in its place, to see that a failed
    /// check and a file that cannot be read back both fail the build (R1-52).
    internal var check: (URL) throws(DictionaryReadError) -> [String]

    /// Makes a builder that uses the whole-file check of `PronounceStore`.
    ///
    /// - Parameter sizeLimit: The largest file the check accepts.
    internal init(sizeLimit: Int) {
        self.sizeLimit = sizeLimit
        check = DictionaryCheck.problems(in:)
    }

    /// Builds a dictionary file, with nothing else to write beside it.
    ///
    /// - Parameters:
    ///   - contents: What it holds.
    ///   - target: Where it goes.
    /// - Returns: The file's size in bytes.
    /// - Throws: `PipelineError.writeFailed` when it cannot be written or moved, `.badManifest`
    ///   when a pronunciation's source has no manifest entry (D-117), and `.checkFailed` when
    ///   the written file breaks a rule of REQ-OUT-1 or is too large.
    internal func build(_ contents: DictionaryContents, to target: URL) throws(PipelineError)
        -> Int
    {
        try build(contents, to: target) {
            // Nothing else is written with this dictionary.
        }
    }

    /// Builds a dictionary file, and writes what goes with it before the file is in place.
    ///
    /// The move into place is the last step (REQ-PIPE-3): whatever else a command writes with
    /// the dictionary, such as the build's report, it writes in `beforeInstalling`, so that a
    /// failure there leaves the old dictionary (R1-48).
    ///
    /// - Parameters:
    ///   - contents: What it holds.
    ///   - target: Where it goes.
    ///   - beforeInstalling: What to do once the new file has passed its check and before it
    ///     takes the target's place.
    /// - Returns: The file's size in bytes.
    /// - Throws: `PipelineError.writeFailed` when it cannot be written or moved, `.badManifest`
    ///   when a pronunciation's source has no manifest entry (D-117), `.checkFailed` when the
    ///   written file breaks a rule of REQ-OUT-1 or is too large, and whatever
    ///   `beforeInstalling` throws.
    internal func build(
        _ contents: DictionaryContents,
        to target: URL,
        beforeInstalling: () throws(PipelineError) -> Void
    ) throws(PipelineError) -> Int {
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
        try write(contents, to: temporary, for: target)
        let size = try checkedSize(of: temporary)
        try beforeInstalling()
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

    /// Writes the new file beside its target.
    ///
    /// - Parameters:
    ///   - contents: What it holds.
    ///   - temporary: Where to write it.
    ///   - target: The file it will replace, for the error.
    /// - Throws: `PipelineError.badManifest` when a pronunciation's source has no manifest entry
    ///   (D-117), and `.writeFailed` for any other failure.
    private func write(_ contents: DictionaryContents, to temporary: URL, for target: URL)
        throws(PipelineError)
    {
        do {
            try DictionaryWriter.write(contents, to: temporary)
        } catch .unknownSource(let code) {
            throw .badManifest(
                "\(code) gives pronunciations but has no entry to credit it in the source table "
                    + "(D-117)")
        } catch {
            throw .writeFailed(path: target.path, reason: "\(error)")
        }
    }

    /// Reopens the written file and checks it and its size (REQ-OUT-1).
    ///
    /// - Parameter temporary: The written file.
    /// - Returns: Its size in bytes.
    /// - Throws: `PipelineError.checkFailed` when the file breaks a rule, cannot be read back,
    ///   or has more than `sizeLimit` bytes.
    private func checkedSize(of temporary: URL) throws(PipelineError) -> Int {
        var problems: [String]
        do {
            problems = try check(temporary)
        } catch {
            problems = ["the file cannot be read back: \(error)"]
        }
        let attributes = try? FileManager.default.attributesOfItem(atPath: temporary.path)
        let size = (attributes?[.size] as? Int) ?? 0
        if size > sizeLimit {
            problems.append("the file has \(size) bytes, more than P-DEV-5's \(sizeLimit)")
        }
        guard problems.isEmpty else {
            throw .checkFailed(problems)
        }
        return size
    }
}
