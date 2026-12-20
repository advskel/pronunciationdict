import Foundation
import SwiftParser
import SwiftSyntax
import Testing

@testable import PronounceGate

/// Tests of the rules on how every target is built, read from the package manifests and the Xcode
/// project (`docs/spec/02-architecture.md` §2 and §4; R3-20, R3-26).
internal struct BuildRulesTests {
    /// The calls of a manifest that declare a target.
    private static let targetKinds: Set<String> = [
        "binaryTarget", "executableTarget", "macro", "plugin", "systemLibrary", "target",
        "testTarget",
    ]

    /// The setting that makes every warning of a target an error (REQ-DEV-7).
    private static let warningsAsErrors = ".treatAllWarnings(as: .error)"

    /// The app target in the Xcode project.
    private static let appTarget = "PronunciationDict"

    /// The Xcode project, in Xcode 27's JSON format, which allows trailing commas.
    private static let projectPath = "PronunciationDict.xcodeproj/project.xcproj"

    /// The folder of every package.
    ///
    /// - Returns: Each package's name, sorted.
    /// - Throws: An error if the folder of the packages cannot be read.
    private static func packages() throws -> [String] {
        let folder = RepositoryRulesTests.root.appendingPathComponent("Packages").path
        return try FileManager.default.contentsOfDirectory(atPath: folder)
            .filter { $0.hasPrefix("Pronounce") }
            .sorted()
    }

    /// The manifest of every package.
    ///
    /// - Returns: Each manifest's path from the repository's folder, and its text.
    /// - Throws: An error if a manifest cannot be read.
    private static func manifests() throws -> [(path: String, text: String)] {
        try packages().map { name in
            let path = "Packages/\(name)/Package.swift"
            return (path, try RepositoryRulesTests.text(of: path))
        }
    }

    /// Finds the calls in a manifest that declare a target.
    ///
    /// - Parameter node: The manifest's code, or a part of it.
    /// - Returns: Each call, such as `.target(name: …)`, as its kind and its code.
    private static func targets(in node: Syntax) -> [(kind: String, code: String)] {
        if let call = node.as(FunctionCallExprSyntax.self),
            let member = call.calledExpression.as(MemberAccessExprSyntax.self),
            targetKinds.contains(member.declName.baseName.text)
        {
            return [(member.declName.baseName.text, call.trimmedDescription)]
        }
        return node.children(viewMode: .sourceAccurate).flatMap { targets(in: $0) }
    }

    /// Finds the declarations that carry `@preconcurrency`.
    ///
    /// - Parameters:
    ///   - node: The code, or a part of it.
    ///   - converter: What turns a place in the code into its line.
    /// - Returns: The line of each such attribute.
    private static func preconcurrencyLines(
        in node: Syntax, converter: SourceLocationConverter
    ) -> [Int] {
        if let attribute = node.as(AttributeSyntax.self),
            attribute.attributeName.trimmedDescription == "preconcurrency"
        {
            return [attribute.startLocation(converter: converter).line]
        }
        return node.children(viewMode: .sourceAccurate).flatMap { child in
            preconcurrencyLines(in: child, converter: converter)
        }
    }

    /// Finds `@preconcurrency` in a piece of Swift code.
    ///
    /// - Parameter source: The code.
    /// - Returns: The line of each such attribute.
    private static func preconcurrencyLines(in source: String) -> [Int] {
        let tree = Parser.parse(source: source)
        let converter = SourceLocationConverter(fileName: "", tree: tree)
        return preconcurrencyLines(in: Syntax(tree), converter: converter)
    }

    /// Reads the app target's build settings and the project's own, which the target's override.
    ///
    /// - Returns: The target's settings, then the project's.
    /// - Throws: An error if the project file cannot be read, or holds no app target.
    private static func appSettings() throws -> [[String: Any]] {
        let data = try Data(
            contentsOf: RepositoryRulesTests.root.appendingPathComponent(projectPath))
        let project = try #require(
            try JSONSerialization.jsonObject(with: data, options: .json5Allowed) as? [String: Any])
        let targets = try #require(project["targets"] as? [[String: Any]])
        let app = try #require(targets.first { $0["name"] as? String == appTarget })
        return [
            try #require(app["build-settings"] as? [String: Any]),
            try #require(project["build-settings"] as? [String: Any]),
        ]
    }

    /// The values a setting takes for the app target, in any configuration or SDK.
    ///
    /// - Parameter setting: The setting's name, such as `SWIFT_VERSION`.
    /// - Returns: The value of the setting itself and of each conditional form of it, such as
    ///   `SWIFT_VERSION[config=Release]`, in the target's settings and the project's.
    /// - Throws: An error if the project file cannot be read.
    private static func appValues(of setting: String) throws -> [String] {
        try appSettings().flatMap { settings in
            settings.filter { $0.key == setting || $0.key.hasPrefix(setting + "[") }
                .map { "\($0.value)" }
        }
    }

    @Test
    internal func `REQ-DEV-7 every target of every package treats warnings as errors`() throws {
        let manifests = try Self.manifests()
        #expect(manifests.count == 6)
        for manifest in manifests {
            let found = Self.targets(in: Syntax(Parser.parse(source: manifest.text)))
            #expect(found.count >= 2, "\(manifest.path) declares \(found.count) targets")
            for target in found {
                #expect(
                    target.code.contains(Self.warningsAsErrors),
                    "a \(target.kind) of \(manifest.path) lets warnings through")
            }
        }
    }

    @Test
    internal func `REQ-DEV-7 the scan sees a target that lets warnings through (R3-20)`() {
        let manifest = """
            let package = Package(name: "P", targets: [
                .target(name: "A", swiftSettings: [.treatAllWarnings(as: .error)]),
                .testTarget(name: "B", dependencies: ["A"]),
            ])
            """
        let found = Self.targets(in: Syntax(Parser.parse(source: manifest)))
        #expect(found.map(\.kind) == ["target", "testTarget"])
        #expect(found.map { $0.code.contains(Self.warningsAsErrors) } == [true, false])
    }

    @Test
    internal func `REQ-ARCH-5 every package is built in the Swift 6 language mode`() throws {
        let toolsVersion = try Regex(#"^// swift-tools-version:\s*6\.\d+"#)
        let olderMode = try Regex(#"swiftLanguageModes?\b[^\n]*\.v[3-5]"#)
        for manifest in try Self.manifests() {
            #expect(manifest.text.prefixMatch(of: toolsVersion) != nil, "\(manifest.path)")
            #expect(!manifest.text.contains(olderMode), "\(manifest.path) sets an older mode")
        }
    }

    @Test
    internal func `REQ-ARCH-5 the app target uses Swift 6 and the main actor by default`() throws {
        let versions = try Self.appValues(of: "SWIFT_VERSION")
        #expect(!versions.isEmpty)
        #expect(versions.allSatisfy { $0 == "6" || $0.hasPrefix("6.") }, "\(versions)")
        #expect(try Self.appValues(of: "SWIFT_DEFAULT_ACTOR_ISOLATION") == ["MainActor"])
    }

    @Test
    internal func `REQ-DEV-7 the app target treats warnings as errors`() throws {
        for setting in ["SWIFT_TREAT_WARNINGS_AS_ERRORS", "GCC_TREAT_WARNINGS_AS_ERRORS"] {
            let values = try Self.appValues(of: setting)
            #expect(!values.isEmpty, "\(setting) is not set")
            #expect(values.allSatisfy { $0 == "YES" }, "\(setting) is \(values)")
        }
    }

    @Test
    internal func `D-294 the evaluation set is bundled in a Debug build only`() throws {
        // The set is one of the app's resources, left out of a Release build by name.
        let project = try String(
            contentsOf: RepositoryRulesTests.root.appendingPathComponent(Self.projectPath),
            encoding: .utf8)
        #expect(project.contains(#"{ "path": "testset.jsonl", "target-membership""#))
        let excluded = try Self.appSettings().compactMap { settings in
            settings["EXCLUDED_SOURCE_FILE_NAMES[config=Release]"] as? String
        }
        #expect(excluded == ["testset.jsonl"])
        #expect(try Self.appValues(of: "EXCLUDED_SOURCE_FILE_NAMES").count == 1)
    }

    @Test
    internal func `REQ-DEV-7 no declaration carries @preconcurrency (D-276)`() throws {
        let root = RepositoryRulesTests.root
        let folders =
            try Self.packages().flatMap { name in
                ["Sources", "Tests"].map { "Packages/\(name)/\($0)" }
            } + ["App"]
        let paths = folders.map { root.appendingPathComponent($0).path }
            .filter { FileManager.default.fileExists(atPath: $0) }
        let files = try SourceFiles.swiftFiles(under: paths)
        #expect(files.count > 1)
        for file in files {
            let lines = Self.preconcurrencyLines(
                in: try String(contentsOfFile: file, encoding: .utf8))
            #expect(lines.isEmpty, "\(file) has @preconcurrency at lines \(lines)")
        }
    }

    @Test
    internal func `REQ-DEV-7 the scan sees @preconcurrency on any declaration (D-276)`() {
        let source = """
            // @preconcurrency in a comment is not an attribute.
            @preconcurrency import Dispatch
            @preconcurrency
            @MainActor public final class Model {}
            public struct Clock { @preconcurrency public func sleep() {} }
            let text = "@preconcurrency"
            """
        #expect(Self.preconcurrencyLines(in: source) == [2, 3, 5])
    }

    @Test
    internal func `REQ-ARCH-6 each package has one constants type`() throws {
        let typeName = try Regex(#"\b(enum|struct|class)\s+(\w*Constants)\b"#)
        let fileName = try Regex(#"^(\w+Constants)(\+\w+)?\.swift$"#)
        for package in try Self.packages() {
            let sources = RepositoryRulesTests.root
                .appendingPathComponent("Packages/\(package)/Sources").path
            var types: [String] = []
            var fileBases: Set<String> = []
            for file in try SourceFiles.swiftFiles(under: [sources]) {
                let code = try String(contentsOfFile: file, encoding: .utf8)
                let declared = code.matches(of: typeName).compactMap { $0.output[2].substring }
                types += declared.map(String.init)
                let name = URL(fileURLWithPath: file).lastPathComponent
                if let match = name.wholeMatch(of: fileName), let base = match.output[1].substring {
                    fileBases.insert(String(base))
                }
            }
            #expect(types.count == 1, "\(package) declares \(types)")
            #expect(fileBases == Set(types), "\(package)'s constants files are \(fileBases)")
        }
    }

    @Test
    internal func `REQ-ARCH-3 PronounceGate depends only on swift-syntax`() throws {
        let manifest = try RepositoryRulesTests.text(of: "Packages/PronounceGate/Package.swift")
        let packages = manifest.components(separatedBy: ".package(").dropFirst()
        #expect(packages.count == 1)
        #expect(
            packages.allSatisfy { package in
                package.hasPrefix("url: \"https://github.com/swiftlang/swift-syntax.git\"")
            })
    }

    @Test
    internal func `D-53 every SwiftLint exception is one line (R4-24)`() throws {
        // `:this` or `:next` covers one line; a bare `disable` covers all that follows it.
        let wide = try Regex(#"swiftlint:(disable|enable)(?![:\w])"#)
        let root = RepositoryRulesTests.root
        let folders =
            try Self.packages().map { "Packages/\($0)" } + ["App"]
        let files = try SourceFiles.swiftFiles(
            under: folders.map { root.appendingPathComponent($0).path })
        #expect(files.count > 1)
        for file in files {
            let code = try String(contentsOfFile: file, encoding: .utf8)
            #expect(!code.contains(wide), "\(file) has an exception wider than one line")
        }
        // Written in two parts, so that this file does not hold what it looks for.
        let command = "// swiftlint:" + "disable"
        #expect((command + " unused_parameter").contains(wide))
        #expect(!(command + ":next unused_parameter - why").contains(wide))
    }

    @Test
    internal func `REQ-DEV-3 SwiftLint leaves out Claude Code's folder (R4-23)`() throws {
        // A worktree under .claude/worktrees/ is another branch's checkout.
        let configuration = try RepositoryRulesTests.text(of: ".swiftlint.yml")
        let excluded = try #require(
            configuration.components(separatedBy: "\nexcluded:\n").dropFirst().first)
        let entries = excluded.split(separator: "\n").prefix { $0.hasPrefix("  ") }
        #expect(entries.contains("  - \".claude\""))
    }

    @Test
    internal func `REQ-SEC-2 the gate builds only the versions the resolved files fix (R4-3)`()
        throws
    {
        // A missing or changed resolved-versions file then fails a lane instead of resolving
        // anew.
        let makefile = try RepositoryRulesTests.text(of: "Makefile")
        #expect(makefile.contains("RESOLVED_ONLY := --only-use-versions-from-resolved-file\n"))
        #expect(makefile.contains("XCODE_RESOLVED_ONLY := -disableAutomaticPackageResolution\n"))
        let commands = makefile.replacingOccurrences(of: "\\\n", with: " ")
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let builds = commands.filter { line in
            line.hasPrefix("swift build") || line.hasPrefix("swift test")
                || line.contains("$$(swift ")
        }
        #expect(builds.count >= 3)
        for line in builds {
            #expect(line.contains("$(RESOLVED_ONLY)"), "\(line)")
        }
        let apps = commands.filter { $0.hasPrefix("xcodebuild") }
        #expect(apps.count == 3)
        for line in apps {
            #expect(line.contains("$(XCODE_RESOLVED_ONLY)"), "\(line)")
        }
    }
}
