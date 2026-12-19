import Foundation
import SwiftParser
import SwiftSyntax
import Testing

@testable import PronounceGate

/// The repository's rules for the model engines' package (A-12, D-258).
internal struct FallbackRulesTests {
    @Test
    internal func `D-258 PronounceFallback depends on PronounceKit and swift-bart-g2p 0.4`() throws
    {
        let manifest = try RepositoryRulesTests.text(of: "Packages/PronounceFallback/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        #expect(packages.count == 2)
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceKit\")") })
        let model =
            #"url: "https://github.com/Jud/swift-bart-g2p.git", .upToNextMinor(from: "0.4.0")"#
        #expect(packages.contains { $0.contains(model) })
        let resolved = try RepositoryRulesTests.text(
            of: "Packages/PronounceFallback/Package.resolved")
        #expect(resolved.contains("\"version\" : \"0.4."))
    }

    @Test
    internal func `D-258 the pipeline resolves swift-bart-g2p on 0.4, as the app does`() throws {
        // The evaluation runs the engine that ships (REQ-FB-10, D-292), so the pipeline's lock
        // file pins the same line.
        let resolved = try RepositoryRulesTests.text(
            of: "Packages/PronouncePipeline/Package.resolved")
        let entry = try #require(
            resolved.components(separatedBy: "\"identity\" : \"swift-bart-g2p\"").dropFirst().first)
        let version = try #require(
            entry.components(separatedBy: "\"version\" : \"").dropFirst().first)
        #expect(version.hasPrefix("0.4."))
    }

    @Test
    internal func `REQ-ARCH-3 the app links PronounceFallback`() throws {
        let project = try RepositoryRulesTests.text(
            of: "PronunciationDict.xcodeproj/project.xcproj")
        #expect(project.contains("\"path\": \"Packages/PronounceFallback\""))
        #expect(project.contains("\"product-name\": \"PronounceFallback\""))
    }

    @Test
    internal func `REQ-ARCH-2 only PronounceFallback imports the small model`() throws {
        let packages = RepositoryRulesTests.root.appendingPathComponent("Packages")
        let others = try FileManager.default.contentsOfDirectory(atPath: packages.path)
            .filter { $0.hasPrefix("Pronounce") && $0 != "PronounceFallback" }
            .map { packages.appendingPathComponent($0).appendingPathComponent("Sources").path }
        let app = RepositoryRulesTests.root.appendingPathComponent("App").path
        let files = try SourceFiles.swiftFiles(under: others + [app])
        #expect(!files.isEmpty)
        for file in files {
            let tree = Parser.parse(source: try String(contentsOfFile: file, encoding: .utf8))
            let imports = RepositoryRulesTests.imports(in: Syntax(tree))
            #expect(!imports.contains("BARTG2P"), "\(file) imports BARTG2P")
        }
    }
}
