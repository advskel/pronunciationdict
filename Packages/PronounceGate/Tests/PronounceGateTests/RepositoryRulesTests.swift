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

    /// The app's String Catalog (REQ-UI-4).
    private static let catalogPath = "App/Localizable.xcstrings"

    /// The app target's resources build phase, as the project file names it (REQ-LIC-4).
    private static let resourcesPhase = "PronunciationDict/resources"

    /// Every key of the String Catalog, each its own English text: the labels (P-ENT-2), the
    /// kinds and the screen's other texts (D-130), and the patterns that place dictionary text
    /// (REQ-UI-10, REQ-UI-11, D-159), as DisplayTexts in PronounceFlow uses them (R2-14).
    private static let screenTexts = [
        "Local", "Own pronunciation", "%@ (original)", "%@ name", "%@ %@", "Small on-phone model",
        "Apple Intelligence",
        "Word", "Name", "Place", "Person", "Brand", "Organization", "Fiction", "Myth / Religion",
        "Title", "Medicine", "Science", "Language / People", "Topic",
        // D-440: VoiceOver's reading of the two kinds with a slash.
        "Myth or religion", "Language or people",
        "Word or name", "Type a word or a name, then tap Search.", "No pronunciation found",
        "May be wrong", "Checked", "The dictionary is missing or damaged. Reinstall the app.",
        "This dictionary is too new for this version of the app. Update the app.",
        "%@ (%@)", "%@, %@", "/%@/", "Source: %@", "Sources: %@",
        "Search %@ ms; key list loading", "Search %@ ms; key list %@ ms, %@ MB",
        "Showing results for %@.", "Search instead for %@.", "Did you mean", "from %@", "%@ + %@",
        "IPA, %@", "testset.jsonl is not in this build.",
        "Favorites", "Settings", "Recent searches", "Clear", "Delete", "Add to Favorites",
        "Remove from Favorites", "Copy", "Share",
        "No favorites yet. Tap the star on a card to add one.", "Remove", "Clear History",
        "Clear your recent searches and saved answers? Favorites are kept.", "Cancel",
        "Data Sources", "Licenses", "About",
        "The dictionary is published under the Creative Commons Attribution-ShareAlike 4.0 "
            + "license (CC BY-SA 4.0), and anyone may download it.",
        "Download the dictionary", "This app's code", "Source code", "Privacy policy",
        "License: %@", "CC BY-SA 4.0", "Apache License 2.0", "BSD 2-Clause License",
        "CC0 1.0 (public domain)",
        "App version %@ (%@)", "Dictionary version %@", "%@: %@", "%@ (%@): %@",
        "%@ (may be wrong)",
        // REQ-UI-10, REQ-UI-11, D-396, D-406: what a card names.
        "%@; %@", "%@ · %@", "%@ more", "Show less", "%@ (local)", "%@ (own pronunciation)",
        "%@ (AI)",
        "%@, written by AI",
        "AI sorted part of the entries into their categories, told which sounds of some words go "
            + "with which part of speech, and chose what comes first where a spelling has several "
            + "meanings. A description it wrote is marked \"(AI)\" unless a source confirmed it. "
            + "AI also wrote how most names from around the world are said, as near as American "
            + "English comes, and how their own languages write and say them.",
        // D-430, D-431: clear cards.
        "noun", "verb", "adjective", "adverb", "past tense", "past participle", "present tense",
        "determiner", "pronoun", "preposition", "interjection", "conjunction", "numeral",
        "also %@", "Also said", "Both are common in the US", "All %@ are common in the US",
        "AI answer, may be wrong",
        "Not in the dictionary. This pronunciation is an AI guess and may be wrong.",
        "Speaking speed", "Very slow", "Slow", "Normal", "Fast",
        "Sources", "Done",
        "With the model's weights, bart_g2p.safetensors, from "
            + "PeterReid/graphemes_to_phonemes_en_us on Hugging Face, also under the Apache "
            + "License 2.0.",
        // D-294: the Debug-only evaluation run.
        "Run evaluation", "Start", "Share answers", "The answers file could not be written.",
        "Asked %@ of %@",
        // D-336, D-341: the Listen button's name and the Debug-only Speech check.
        "Listen", "Speech check",
        // REQ-UI-24, REQ-UI-32, D-369: the lookup's Debug line and the Debug-only Timing check.
        "Lookup %@ ms until the first card", "Timing check", "Timing on the full dictionary…",
        "Share figures", "The dictionary could not be timed.",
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
    /// An import of one declaration or submodule counts as an import of its module: `import
    /// struct GRDB.DatabaseQueue` imports GRDB (R3-20).
    ///
    /// - Parameter node: The code.
    /// - Returns: The name of each imported module, the first part of each import's path.
    internal static func imports(in node: Syntax) -> [String] {
        if let declaration = node.as(ImportDeclSyntax.self) {
            return declaration.path.first.map { [$0.name.text] } ?? []
        }
        return node.children(viewMode: .sourceAccurate).flatMap { imports(in: $0) }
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
        #expect(found == ["Foundation", "Other", "UIKit"])
    }

    @Test
    internal func `REQ-ARCH-2 an import of one declaration counts as its module's (R3-20)`() {
        let source = """
            import struct GRDB.DatabaseQueue
            internal import enum BARTG2P.Model
            import GRDB
            """
        let found = Self.imports(in: Syntax(Parser.parse(source: source)))
        #expect(found == ["GRDB", "BARTG2P", "GRDB"])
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
        // `02` §1: PronounceKit and PronounceStore (M6), PronounceFallback from M18 (D-136, D-292),
        // and PronounceFlow from M31, for the review's lines (REQ-REV-5); D-26 approves
        // swift-argument-parser and SwiftSoup only; M5 uses the first (D-95), and M10 the second
        // (D-156).
        let manifest = try Self.text(of: "Packages/PronouncePipeline/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        let parser = "url: \"https://github.com/apple/swift-argument-parser.git\""
        let soup = "url: \"https://github.com/scinfu/SwiftSoup.git\""
        #expect(packages.count == 6)
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceKit\")") })
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceStore\")") })
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceFallback\")") })
        #expect(packages.contains { $0.hasPrefix("path: \"../PronounceFlow\")") })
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
