import Foundation
import Testing

@testable import PronounceKit

/// Tests that a value of `00-parameters.md` that PronounceKit holds is written once, here, and
/// read from here by the other packages (REQ-ARCH-6, D-276, D-354).
internal struct KitConstantsTests {
    /// The folder of every package, found from this file's place in the repository.
    private static let packagesURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// The IDs this package's constants cite that another package may cite too: P-SRC, whose
    /// codes are each written once, some here and the rest in the pipeline; and P-SRCH-7, which
    /// this package cites only to explain D-307's margin.
    private static let sharedIDs: Set<String> = ["P-SRC", "P-SRCH-7"]

    /// The parameter IDs a file cites.
    ///
    /// - Parameter text: The file's text.
    /// - Returns: The IDs, such as P-SRCH-6.
    private static func parameterIDs(in text: String) -> Set<String> {
        let pattern = /P-[A-Z]+(-[0-9]+)?/
        return Set(text.matches(of: pattern).map { String($0.output.0) })
    }

    /// The text of every constants file of the other packages' sources, by path.
    ///
    /// - Returns: The texts.
    /// - Throws: An error when a folder or file cannot be read.
    private static func otherConstantsFiles() throws -> [String: String] {
        var texts: [String: String] = [:]
        let manager = FileManager.default
        for package in try manager.contentsOfDirectory(atPath: packagesURL.path)
        where package.hasPrefix("Pronounce") && package != "PronounceKit" {
            let sources = packagesURL.appendingPathComponent("\(package)/Sources/\(package)")
            guard let files = try? manager.contentsOfDirectory(atPath: sources.path) else {
                continue
            }
            for file in files where file.contains("Constants") && file.hasSuffix(".swift") {
                let url = sources.appendingPathComponent(file)
                texts["\(package)/\(file)"] = try String(contentsOf: url, encoding: .utf8)
            }
        }
        return texts
    }

    @Test
    internal func `REQ-ARCH-6 no other package's constants cite a value this package holds`()
        throws
    {
        let own = try String(
            contentsOf: Self.packagesURL.appendingPathComponent(
                "PronounceKit/Sources/PronounceKit/KitConstants.swift"),
            encoding: .utf8)
        let ids = Self.parameterIDs(in: own).subtracting(Self.sharedIDs)
        // R4-15: P-SRCH-6 among them, which `gaps` reads here as the lookup does (D-354).
        #expect(ids.contains("P-SRCH-6"))
        let others = try Self.otherConstantsFiles()
        #expect(!others.isEmpty)
        for (path, text) in others {
            let repeated = Self.parameterIDs(in: text).intersection(ids)
            #expect(repeated.isEmpty, "\(path) cites \(repeated.sorted())")
        }
    }

    @Test
    internal func `REQ-ARCH-6 the source codes this package holds are written nowhere else`()
        throws
    {
        // R4-15: Wikipedia's code was written in two packages.
        let others = try Self.otherConstantsFiles()
        for code in [
            KitConstants.overrideSource, KitConstants.wikipediaSource, KitConstants.generatedSource,
        ] {
            for (path, text) in others {
                #expect(!text.contains("rawValue: \"\(code)\""), "\(path) writes \(code)")
            }
        }
        #expect(SourceCode.wikipedia.rawValue == "wikipedia")
        #expect(SourceCode.generated.rawValue == "generated")
    }

    @Test
    internal func `REQ-ARCH-6 P-SRCH-7's bounds are written only here`() throws {
        // R4-15: the store and the pipeline each wrote 1 and 255.
        let upper = KitConstants.popularityRange.upperBound
        // The value as code writes it, not an ID such as D-255.
        let forms = ["...\(upper)", "= \(upper)", "\(upper).0"]
        for (path, text) in try Self.otherConstantsFiles() {
            for form in forms {
                #expect(!text.contains(form), "\(path) writes \(form)")
            }
        }
        #expect(PopularityScale.range == 1...255)
    }
}
