import Foundation
import SwiftParser
import SwiftSyntax
import Testing

@testable import PronounceGate

/// Tests of the rules on what may depend on what (`docs/spec/02-architecture.md` §2), read from
/// the repository's own files.
internal struct RepositoryRulesTests {
    /// The repository's folder, found from this file's place in it.
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// Reads a text file of the repository.
    ///
    /// - Parameter path: The file's path from the repository's folder.
    /// - Returns: The file's text.
    /// - Throws: An error if the file cannot be read.
    private static func text(of path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// Lists the modules that a piece of Swift code imports, wherever the imports stand.
    ///
    /// - Parameter node: The code.
    /// - Returns: The name of each imported module.
    private static func imports(in node: Syntax) -> [String] {
        if let declaration = node.as(ImportDeclSyntax.self) {
            return [declaration.path.trimmedDescription]
        }
        return node.children(viewMode: .sourceAccurate).flatMap { imports(in: $0) }
    }

    /// The Swift files of the app and of the packages it links.
    ///
    /// - Returns: Each file's path.
    /// - Throws: An error if a folder cannot be read.
    private static func appFiles() throws -> [String] {
        let folders =
            ["App"]
            + ["PronounceFlow", "PronounceKit", "PronounceStore"].map { name in
                "Packages/\(name)/Sources"
            }
        return try SourceFiles.swiftFiles(
            under: folders.map { root.appendingPathComponent($0).path })
    }

    /// The files among the app's whose code matches a pattern.
    ///
    /// - Parameter pattern: A regular expression.
    /// - Returns: Each matching file's path.
    /// - Throws: An error if a file cannot be read or the pattern is not valid.
    private static func appFiles(matching pattern: String) throws -> [String] {
        let expression = try Regex(pattern)
        return try appFiles().filter { file in
            try String(contentsOfFile: file, encoding: .utf8).contains(expression)
        }
    }

    @Test
    internal func `REQ-ARCH-1 PronounceKit has no package dependency`() throws {
        let manifest = try Self.text(of: "Packages/PronounceKit/Package.swift")
        #expect(manifest.contains("name: \"PronounceKit\""))
        #expect(!manifest.contains(".package("))
    }

    @Test
    internal func `REQ-ARCH-1 PronounceKit imports only Foundation`() throws {
        let sources = Self.root.appendingPathComponent("Packages/PronounceKit/Sources").path
        let files = try SourceFiles.swiftFiles(under: [sources])
        #expect(!files.isEmpty)
        for file in files {
            let tree = Parser.parse(source: try String(contentsOfFile: file, encoding: .utf8))
            let others = Self.imports(in: Syntax(tree)).filter { $0 != "Foundation" }
            #expect(others.isEmpty, "\(file) imports \(others)")
        }
    }

    @Test
    internal func `REQ-ARCH-1 an import is seen wherever it stands`() {
        let source = """
            import Foundation
            @testable import struct Other.Thing
            #if canImport(UIKit)
                internal import UIKit
            #endif
            """
        let found = Self.imports(in: Syntax(Parser.parse(source: source)))
        #expect(found == ["Foundation", "Other.Thing", "UIKit"])
    }

    @Test
    internal func `REQ-ARCH-3 the Xcode project holds neither the pipeline nor the gate's tools`()
        throws
    {
        let project = try Self.text(of: "PronunciationDict.xcodeproj/project.xcproj")
        #expect(project.contains("Packages/PronounceKit"))
        #expect(!project.contains("PronouncePipeline"))
        #expect(!project.contains("PronounceGate"))
    }

    @Test
    internal func `REQ-ARCH-3 PronounceStore depends only on PronounceKit and GRDB`() throws {
        let manifest = try Self.text(of: "Packages/PronounceStore/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        #expect(packages.count == 2)
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceKit\")") })
        #expect(
            packages.contains { $0.hasPrefix("url: \"https://github.com/groue/GRDB.swift.git\"") })
    }

    @Test
    internal func `REQ-ARCH-3 PronouncePipeline depends only on its approved packages`() throws {
        // `02` §1: PronounceKit and PronounceStore (M6); D-26 approves swift-argument-parser and
        // SwiftSoup only, and M5 uses the first (D-95).
        let manifest = try Self.text(of: "Packages/PronouncePipeline/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        let parser = "url: \"https://github.com/apple/swift-argument-parser.git\""
        #expect(packages.count == 3)
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceKit\")") })
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceStore\")") })
        #expect(packages.contains { $0.hasPrefix(parser) })
    }

    @Test
    internal func `REQ-ARCH-2 only PronounceStore imports GRDB`() throws {
        let packages = Self.root.appendingPathComponent("Packages")
        let others = try FileManager.default.contentsOfDirectory(atPath: packages.path)
            .filter { $0.hasPrefix("Pronounce") && $0 != "PronounceStore" }
            .map { packages.appendingPathComponent($0).appendingPathComponent("Sources").path }
        let files = try SourceFiles.swiftFiles(
            under: others + [Self.root.appendingPathComponent("App").path])
        #expect(!files.isEmpty)
        for file in files {
            let tree = Parser.parse(source: try String(contentsOfFile: file, encoding: .utf8))
            #expect(!Self.imports(in: Syntax(tree)).contains("GRDB"), "\(file) imports GRDB")
        }
    }

    @Test
    internal func `REQ-ARCH-3 the app links PronounceStore`() throws {
        let project = try Self.text(of: "PronunciationDict.xcodeproj/project.xcproj")
        #expect(project.contains("\"path\": \"Packages/PronounceStore\""))
        #expect(project.contains("\"product-name\": \"PronounceStore\""))
    }

    @Test
    internal func `REQ-ARCH-3 PronounceFlow depends only on PronounceKit and PronounceStore`()
        throws
    {
        let manifest = try Self.text(of: "Packages/PronounceFlow/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        #expect(packages.count == 2)
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceKit\")") })
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceStore\")") })
    }

    @Test
    internal func `REQ-ARCH-3 the app links PronounceFlow`() throws {
        let project = try Self.text(of: "PronunciationDict.xcodeproj/project.xcproj")
        #expect(project.contains("\"path\": \"Packages/PronounceFlow\""))
        #expect(project.contains("\"product-name\": \"PronounceFlow\""))
    }

    @Test
    internal func `REQ-ARCH-4 the app has no networking code`() throws {
        #expect(try Self.appFiles().count > 1)
        let networking =
            #"URLSession|URLRequest|NSURLConnection|NWConnection|CFNetwork|import\s+Network\b"#
        #expect(try Self.appFiles(matching: networking).isEmpty)
    }

    @Test
    internal func `REQ-PRIV-6 the app writes nothing to a log`() throws {
        let logging = #"\b(print|debugPrint|NSLog|os_log|dump)\(|\bLogger\b|import\s+os\b|OSLog"#
        #expect(try Self.appFiles(matching: logging).isEmpty)
    }

    @Test
    internal func `REQ-ARCH-4 the scans see what they look for`() throws {
        let networking = try Regex(#"URLSession|import\s+Network\b"#)
        let logging = try Regex(#"\b(print|NSLog)\(|\bLogger\b"#)
        #expect("let s = URLSession.shared".contains(networking))
        #expect("import  Network".contains(networking))
        #expect(!"import NetworkStatus".contains(networking))
        #expect("print(query)".contains(logging))
        #expect(!"fingerprint(x)".contains(logging))
    }

    @Test
    internal func `P-ENT-2 the String Catalog holds each label's text`() throws {
        let catalog = try Self.text(of: "App/Localizable.xcstrings")
        let texts = [
            "Common US", "Also heard", "Local", "Own pronunciation", "American English",
            "%@ (original)", "From its parts", "AI answer", "On-phone guess",
        ]
        for text in texts {
            #expect(catalog.contains("\"\(text)\" : {"), "no \(text)")
        }
    }
}
