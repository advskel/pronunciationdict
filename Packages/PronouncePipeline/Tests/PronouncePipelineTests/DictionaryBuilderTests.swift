import Foundation
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the checked, safe write of a dictionary file, above all of its failures, each of
/// which must leave the old file where it was (REQ-OUT-1, REQ-PIPE-3, R1-48, R1-52).
internal struct DictionaryBuilderTests {
    /// The temporary file's name beside a target named `d.sqlite`.
    private static let temporaryName = ".d.sqlite.new"

    /// The permissions of a folder nothing can be written in.
    private static let readOnly = 0o555

    /// The permissions of a folder its owner can write in.
    private static let writable = 0o755

    /// A builder with the size limit of P-DEV-5.
    private static var builder: DictionaryBuilder {
        DictionaryBuilder(sizeLimit: PipelineConstants.largestDictionary)
    }

    /// The contents of a dictionary with one entry from CMUdict.
    ///
    /// - Parameters:
    ///   - spelling: The entry's spelling.
    ///   - dataVersion: The data version; an empty one is refused by the writer.
    /// - Returns: The contents.
    /// - Throws: An error when the record or the merge fails.
    private static func contents(_ spelling: String = "lead", dataVersion: String = "2026-12-15")
        throws -> DictionaryContents
    {
        let merged = try MergeFixture.merge([try MergeFixture.word("cmudict", spelling, ["lid"])])
        let source = DictionarySource(
            code: PipelineConstants.cmudict,
            name: "CMUdict",
            rank: 9,
            license: "l",
            url: "u",
            version: "v",
            credit: "c"
        )
        return DictionaryContents(
            dataVersion: dataVersion,
            sources: [source],
            entries: merged.entries,
            searchKeys: merged.searchKeys
        )
    }

    /// The names of the files in a folder, sorted.
    ///
    /// - Parameter folder: The folder.
    /// - Returns: The names.
    /// - Throws: An error when the folder cannot be read.
    private static func files(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    @Test
    internal func `REQ-OUT-1 a failed check fails the build and keeps the old file (R1-52)`()
        throws
    {
        let root = try TemporaryRoot()
        let target = root.url.appendingPathComponent("d.sqlite")
        let size = try Self.builder.build(try Self.contents(), to: target)
        let old = try Data(contentsOf: target)
        #expect(size == old.count)
        var builder = Self.builder
        builder.check = { _ in ["zebra has no key"] }
        #expect(throws: PipelineError.checkFailed(["zebra has no key"])) {
            try builder.build(try Self.contents("zebra"), to: target)
        }
        // A file that cannot be read back at all fails the same way.
        builder.check = { _ throws(DictionaryReadError) in throw .database("locked") }
        #expect {
            try builder.build(try Self.contents("zebra"), to: target)
        } throws: { error in
            guard case PipelineError.checkFailed(let problems) = error else {
                return false
            }
            return problems.count == 1
                && problems.allSatisfy { $0.hasPrefix("the file cannot be read back: ") }
        }
        #expect(try Data(contentsOf: target) == old)
        #expect(try Self.files(in: root.url) == ["d.sqlite"])
    }

    @Test
    internal func `REQ-PIPE-3 the dictionary is moved into place last (R1-48)`() throws {
        let root = try TemporaryRoot()
        let target = root.url.appendingPathComponent("d.sqlite")
        _ = try Self.builder.build(try Self.contents(), to: target)
        let old = try Data(contentsOf: target)
        var seen: Data?
        _ = try Self.builder.build(try Self.contents("zebra"), to: target) {
            seen = FileManager.default.contents(atPath: target.path)
        }
        // The step ran while the old file was still in place, and then the new one took it.
        #expect(seen == old)
        let new = try Data(contentsOf: target)
        #expect(new != old)
        // A step that fails leaves the file it found, and no temporary file.
        let failure = PipelineError.writeFailed(path: "data/out/report.md", reason: "full")
        #expect(throws: failure) {
            try Self.builder.build(try Self.contents("lead"), to: target) {
                () throws(PipelineError) in
                throw failure
            }
        }
        #expect(try Data(contentsOf: target) == new)
        #expect(try Self.files(in: root.url) == ["d.sqlite"])
    }

    @Test
    internal func `REQ-PIPE-3 a temporary file left by a killed build is replaced (R1-52)`() throws
    {
        let root = try TemporaryRoot()
        let target = root.url.appendingPathComponent("d.sqlite")
        try root.write(Data("not a database".utf8), to: Self.temporaryName)
        _ = try Self.builder.build(try Self.contents(), to: target)
        #expect(try DictionaryCheck.problems(in: target).isEmpty)
        #expect(try Self.files(in: root.url) == ["d.sqlite"])
    }

    @Test
    internal func `REQ-PIPE-3 a file that cannot be written or moved fails plainly (R1-52)`()
        throws
    {
        let root = try TemporaryRoot()
        // The target's folder is a file, so it cannot be made.
        try root.write(Data("x".utf8), to: "file")
        let inside = root.url.appendingPathComponent("file/d.sqlite")
        #expect {
            try Self.builder.build(try Self.contents(), to: inside)
        } throws: { error in
            guard case PipelineError.writeFailed(let path, _) = error else {
                return false
            }
            return path.hasSuffix("file/\(Self.temporaryName)")
        }
        // Contents the writer refuses: no data version.
        let folder = root.url.appendingPathComponent("built")
        let target = folder.appendingPathComponent("d.sqlite")
        #expect(throws: PipelineError.writeFailed(path: target.path, reason: "emptyDataVersion")) {
            try Self.builder.build(try Self.contents(dataVersion: ""), to: target)
        }
        #expect(try Self.files(in: folder).isEmpty)
        // The move fails when the folder turns read-only after the new file is written.
        _ = try Self.builder.build(try Self.contents(), to: target)
        let old = try Data(contentsOf: target)
        let manager = FileManager.default
        defer {
            try? manager.setAttributes(
                [.posixPermissions: Self.writable], ofItemAtPath: folder.path)
        }
        #expect {
            try Self.builder.build(try Self.contents("zebra"), to: target) {
                try? manager.setAttributes(
                    [.posixPermissions: Self.readOnly], ofItemAtPath: folder.path)
            }
        } throws: { error in
            guard case PipelineError.writeFailed(let path, _) = error else {
                return false
            }
            return path == target.path
        }
        #expect(try Data(contentsOf: target) == old)
    }
}
