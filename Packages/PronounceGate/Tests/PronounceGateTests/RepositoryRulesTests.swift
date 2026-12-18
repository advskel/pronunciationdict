import Foundation
import SwiftParser
import SwiftSyntax
import Testing

@testable import PronounceGate

/// Tests of the rules on what may depend on what (`docs/spec/02-architecture.md` §2), read from
/// the repository's own files.
internal struct RepositoryRulesTests {
    /// The repository's folder, found from this file's place in it.
    internal static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// What reaches the network from Swift: the URL loading system and its relatives, the Network
    /// framework, web views, CloudKit, remote images, and reading a URL's contents (REQ-ARCH-4,
    /// REQ-PRIV-3, R1-6).
    private static let networkingPattern =
        #"URLSession|URLRequest|NSURLConnection|NWConnection|CFNetwork|"#
        + #"import\s+(Network|WebKit|CloudKit)\b|AsyncImage|contentsOf:\s*URL\(string"#

    /// What writes text to a log or to a crash report: printing, the system's logs, the standard
    /// error stream, and a fatal error whose message holds interpolated text (REQ-PRIV-6, R1-6).
    private static let loggingPattern =
        #"\b(print|debugPrint|NSLog|os_log|dump|fputs|syslog)\(|\bLogger\b|import\s+os\b|OSLog|"#
        + #"standardError|(fatalError|preconditionFailure|assertionFailure)\("[^"]*\\\("#

    /// One sample of each alternative of the two patterns, which the scans must see (R1-6).
    private static let samplesTheScansSee = [
        "let s = URLSession.shared", "var r = URLRequest(url: u)", "NSURLConnection(request: r)",
        "NWConnection(host: h, port: p)", "CFNetworkCopySystemProxySettings()",
        "import  Network", "import WebKit", "import CloudKit", "AsyncImage(url: u)",
        "Data(contentsOf: URL(string: s)!)", "print(query)", "debugPrint(query)",
        "NSLog(query)", "os_log(query)", "dump(query)", "fputs(query, stderr)",
        "syslog(3, query)", "let l = Logger()", "import os", "import OSLog",
        "FileHandle.standardError.write(d)", #"fatalError("no \(query)")"#,
        #"preconditionFailure("no \(query)")"#, #"assertionFailure("no \(query)")"#,
    ]

    /// Code like the scans' samples that they must not take for networking or logging.
    private static let samplesTheScansLeave = [
        "import NetworkStatus", "fingerprint(x)", #"fatalError("unreachable")"#,
        "Data(contentsOf: fileURL)",
    ]

    /// The app's String Catalog (REQ-UI-4).
    private static let catalogPath = "App/Localizable.xcstrings"

    /// The app target's resources build phase, as the project file names it (REQ-LIC-4).
    private static let resourcesPhase = "PronunciationDict/resources"

    /// Every key of the String Catalog, each its own English text: the labels (P-ENT-2), the
    /// kinds and the screen's other texts (D-130), and the patterns that place dictionary text
    /// (REQ-UI-10, REQ-UI-11, D-159), as DisplayTexts in PronounceFlow uses them (R2-14).
    private static let screenTexts = [
        "Common US", "Also heard", "Local", "Own pronunciation", "American English",
        "%@ (original)", "From its parts", "AI answer", "On-phone guess", "Small on-phone model",
        "Apple Intelligence",
        "Word", "Name", "Place", "Person", "Organization", "Topic",
        "Word or name", "Type a word or a name, then tap Search.", "No pronunciation found",
        "May be wrong", "Checked", "The dictionary is missing or damaged. Reinstall the app.",
        "This dictionary is too new for this version of the app. Update the app.",
        "%@ · %@", "%@, %@", "/%@/", "Wikipedia article: %@",
        "Search %@ ms; key list loading", "Search %@ ms; key list %@ ms, %@ MB",
        "Showing results for", "Search instead for", "Did you mean", "from",
        "Favorites", "Settings", "Recent searches", "Clear", "Delete", "Add to Favorites",
        "Remove from Favorites", "Copy", "Share", "More",
        "No favorites yet. Tap the star on a card to add one.", "Remove", "Clear History",
        "Clear your recent searches and saved answers? Favorites are kept.", "Cancel",
        "Data Sources", "Licenses", "About",
        "The dictionary is published under the Creative Commons Attribution-ShareAlike 4.0 "
            + "license (CC BY-SA 4.0), and anyone may download it.",
        "Download the dictionary", "This app's code", "Source code", "Privacy policy",
        "License: %@", "CC BY-SA 4.0", "Apache License 2.0", "BSD 2-Clause License",
        "App version %@ (%@)", "Dictionary version %@", "%@: %@", "%@ (%@): %@",
        "%@ (may be wrong)",
    ]

    /// Reads a text file of the repository.
    ///
    /// - Parameter path: The file's path from the repository's folder.
    /// - Returns: The file's text.
    /// - Throws: An error if the file cannot be read.
    internal static func text(of path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// Lists the modules that a piece of Swift code imports, wherever the imports stand.
    ///
    /// - Parameter node: The code.
    /// - Returns: The name of each imported module.
    internal static func imports(in node: Syntax) -> [String] {
        if let declaration = node.as(ImportDeclSyntax.self) {
            return [declaration.path.trimmedDescription]
        }
        return node.children(viewMode: .sourceAccurate).flatMap { imports(in: $0) }
    }

    /// The Swift files of the app and of every package the Xcode project links, read from the
    /// project file, so that a package linked later is scanned too (R1-6).
    ///
    /// - Returns: Each file's path.
    /// - Throws: An error if the project file or a folder cannot be read.
    private static func appFiles() throws -> [String] {
        let project = try text(of: "PronunciationDict.xcodeproj/project.xcproj")
        let linked = project.matches(of: #/"path": "(Packages/[A-Za-z]+)"/#).map { match in
            "\(match.1)/Sources"
        }
        let folders = ["App"] + Set(linked).sorted()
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
        // SwiftSoup only; M5 uses the first (D-95), and M10 the second (D-156).
        let manifest = try Self.text(of: "Packages/PronouncePipeline/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        let parser = "url: \"https://github.com/apple/swift-argument-parser.git\""
        let soup = "url: \"https://github.com/scinfu/SwiftSoup.git\""
        #expect(packages.count == 4)
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceKit\")") })
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceStore\")") })
        #expect(packages.contains { $0.hasPrefix(parser) })
        #expect(packages.contains { $0.hasPrefix(soup) })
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
    internal func `REQ-ARCH-3 PronounceFlow depends only on our other packages`() throws {
        let manifest = try Self.text(of: "Packages/PronounceFlow/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        #expect(packages.count == 3)
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceFallback\")") })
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
        #expect(try Self.appFiles(matching: Self.networkingPattern).isEmpty)
    }

    @Test
    internal func `REQ-PRIV-6 the app writes nothing to a log`() throws {
        #expect(try Self.appFiles(matching: Self.loggingPattern).isEmpty)
    }

    @Test
    internal func `REQ-ARCH-4 the scans see what they look for (R1-6)`() throws {
        let either = try Regex(Self.networkingPattern + "|" + Self.loggingPattern)
        for sample in Self.samplesTheScansSee {
            #expect(sample.contains(either), "not seen: \(sample)")
        }
        for sample in Self.samplesTheScansLeave {
            #expect(!sample.contains(either), "taken wrongly: \(sample)")
        }
    }

    @Test
    internal func `REQ-ARCH-4 the scans cover every package the app links (R1-6)`() throws {
        let folders = Set(
            try Self.appFiles().compactMap { path in
                path.components(separatedBy: "/Packages/").last?.components(separatedBy: "/").first
            })
        #expect(
            folders.isSuperset(of: [
                "PronounceFallback", "PronounceFlow", "PronounceKit", "PronounceStore",
            ]))
    }

    @Test
    internal func `D-120 the app never uses the dictionary's writer or whole-file check (R1-12)`()
        throws
    {
        let flow = Self.root.appendingPathComponent("Packages/PronounceFlow/Sources").path
        let app = Self.root.appendingPathComponent("App").path
        let pattern = try Regex(#"\b(DictionaryWriter|DictionaryCheck|DictionaryContents)\b"#)
        for file in try SourceFiles.swiftFiles(under: [app, flow]) {
            let code = try String(contentsOfFile: file, encoding: .utf8)
            #expect(!code.contains(pattern), "\(file) uses the writer or the check")
        }
    }

    @Test
    internal func `P-ENT-2 the String Catalog holds each text the screen shows (R2-14)`() throws {
        let data = try Data(contentsOf: Self.root.appendingPathComponent(Self.catalogPath))
        let catalog = try JSONDecoder().decode(StringCatalog.self, from: data)
        #expect(catalog.sourceLanguage == "en")
        for key in Self.screenTexts {
            let english = catalog.strings[key]?.localizations["en"]?.stringUnit.value
            #expect(english == key, "\(key) is \(english ?? "missing") in the catalog")
        }
        #expect(Set(catalog.strings.keys) == Set(Self.screenTexts))
    }

    @Test
    internal func `REQ-LIC-4 each license text Licenses shows is in the repository and the app`()
        throws
    {
        let items = try Self.text(
            of: "Packages/PronounceFlow/Sources/PronounceFlow/LicenseItem.swift")
        let names = items.matches(of: #/fileName: "([^"]+)"\)/#).map { String($0.1) }
        #expect(names.count > 1)
        let project = try Self.text(of: "PronunciationDict.xcodeproj/project.xcproj")
        for name in names {
            let path = name == "LICENSE" ? name : "licenses/\(name)"
            let exists = FileManager.default.fileExists(
                atPath: Self.root.appendingPathComponent(path).path)
            #expect(exists, "\(path) is missing")
            let member =
                #"{ "path": "\#(name)", "target-membership": [ "\#(Self.resourcesPhase)" ] }"#
            #expect(project.contains(member), "\(name) is not a resource of the app")
        }
    }
}
