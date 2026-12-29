import Foundation
import Testing

@testable import PronounceGate

/// Tests of the repository's security rules (`09` §4): no secret in what git holds (REQ-SEC-1),
/// and every third-party package pinned, with its resolved-versions file in git (REQ-SEC-2, R4-3).
internal struct SecurityRulesTests {
    /// The resolved-versions file of the app, which Xcode keeps (REQ-SEC-2).
    private static let appResolved =
        "PronunciationDict.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"

    /// The package that may be fixed only at one exact version (P-VER-11).
    private static let exactPackage = "swift-syntax"

    /// What a secret looks like: a private key, and the keys and tokens of the common services,
    /// AI services included (REQ-SEC-1, D-35).
    private static let secretPattern =
        #"-----BEGIN [A-Z ]*PRIVATE KEY-----|\bAKIA[0-9A-Z]{16}\b|\bgh[pousr]_[A-Za-z0-9]{36}\b|"#
        + #"\bgithub_pat_[A-Za-z0-9_]{22,}|\bsk-(ant-|proj-)?[A-Za-z0-9_-]{20,}|"#
        + #"\bxox[abprs]-[A-Za-z0-9-]{10,}|\bAIza[0-9A-Za-z_-]{35}\b|\bhf_[A-Za-z]{30,}\b"#

    /// The names of files that hold secrets, which git must not hold (REQ-SEC-1).
    private static let secretFilePattern =
        #"(^|/)\.env(\.[^/]*)?$|\.(pem|p8|p12|mobileprovision|keystore)$"#

    /// The file git keeps beside a secrets file as a model, which holds none.
    private static let secretsExample = ".env.example"

    /// Whether a text has a match of a pattern, by Foundation's engine, which reads the hundreds of
    /// megabytes of AI answers several times faster than `Regex` does (M35).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - pattern: The pattern.
    /// - Returns: True when it has one.
    private static func holds(_ text: String, _ pattern: NSRegularExpression) -> Bool {
        pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// The files git holds.
    ///
    /// - Returns: Each file's path from the repository's folder.
    /// - Throws: An error if git cannot be run.
    private static func trackedFiles() throws -> [String] {
        let listing = try ProcessCommandRunner().run([
            "git", "-C", RepositoryRulesTests.root.path, "-c", "core.quotePath=false", "ls-files",
        ])
        #expect(listing.status == 0, "\(listing.output)")
        return listing.output.split(separator: "\n").map(String.init)
    }

    /// The package each manifest depends on by URL, with its requirement as written.
    ///
    /// - Parameter manifest: A package manifest's text.
    /// - Returns: Each dependency's identity, such as `grdb.swift`, and its requirement, such as
    ///   `.upToNextMinor(from: "7.12.1")`.
    private static func remoteDependencies(
        in manifest: String
    ) -> [(identity: String, requirement: String)] {
        manifest.matches(
            of: #/\.package\(\s*url:\s*"([^"]+)",\s*(.+)\)\s*,?\s*$/#.anchorsMatchLineEndings()
        )
        .map { match in
            let url = String(match.1)
            let name = url.split(separator: "/").last.map(String.init) ?? url
            let identity = name.hasSuffix(".git") ? String(name.dropLast(".git".count)) : name
            return (identity.lowercased(), String(match.2))
        }
    }

    /// The requirements a manifest may give a package fixed at a version (REQ-SEC-2).
    ///
    /// - Parameters:
    ///   - identity: The package's identity.
    ///   - version: The version P-VER-7 to P-VER-11 fix it at.
    /// - Returns: The exact version for swift-syntax; the version's minor line for the others,
    ///   in either of its two forms.
    private static func allowedRequirements(of identity: String, at version: String) -> [String] {
        guard identity != exactPackage else {
            return ["exact: \"\(version)\""]
        }
        let parts = version.split(separator: ".").compactMap { Int($0) }
        guard parts.count == 3 else {
            return []
        }
        return [
            ".upToNextMinor(from: \"\(version)\")",
            "\"\(version)\"..<\"\(parts[0]).\(parts[1] + 1).0\"",
        ]
    }

    /// The versions a resolved-versions file fixes.
    ///
    /// - Parameter path: The file's path from the repository's folder.
    /// - Returns: Each package's identity and version.
    /// - Throws: An error if the file cannot be read or is not a resolved-versions file.
    private static func resolvedVersions(of path: String) throws -> [String: String] {
        let data = try Data(contentsOf: RepositoryRulesTests.root.appendingPathComponent(path))
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let pins = try #require(root["pins"] as? [[String: Any]])
        var versions: [String: String] = [:]
        for pin in pins {
            let identity = try #require(pin["identity"] as? String)
            let state = try #require(pin["state"] as? [String: Any])
            versions[identity] = state["version"] as? String ?? ""
        }
        return versions
    }

    /// The packages, by folder from the repository's, that depend on a package by URL.
    ///
    /// - Returns: Each folder and its manifest's dependencies.
    /// - Throws: An error if a manifest cannot be read.
    private static func packagesWithRemoteDependencies() throws -> [(
        folder: String, dependencies: [(identity: String, requirement: String)]
    )] {
        let packages = RepositoryRulesTests.root.appendingPathComponent("Packages")
        return try FileManager.default.contentsOfDirectory(atPath: packages.path)
            .filter { $0.hasPrefix("Pronounce") }
            .sorted()
            .map { name in
                let folder = "Packages/\(name)"
                let manifest = try RepositoryRulesTests.text(of: "\(folder)/Package.swift")
                return (folder, remoteDependencies(in: manifest))
            }
            .filter { !$0.dependencies.isEmpty }
    }

    /// Every resolved-versions file of the repository: each package's that depends on a package
    /// by URL, any other package's that has one, and the app's.
    ///
    /// - Returns: Each file's path from the repository's folder.
    /// - Throws: An error if a manifest or the packages' folder cannot be read.
    private static func resolvedFiles() throws -> [String] {
        let packages = RepositoryRulesTests.root.appendingPathComponent("Packages")
        let present = try FileManager.default.contentsOfDirectory(atPath: packages.path)
            .filter { $0.hasPrefix("Pronounce") }
            .map { "Packages/\($0)/Package.resolved" }
            .filter { path in
                FileManager.default.fileExists(
                    atPath: RepositoryRulesTests.root.appendingPathComponent(path).path)
            }
        let required = try packagesWithRemoteDependencies().map { "\($0.folder)/Package.resolved" }
        return Set(present + required + [appResolved]).sorted()
    }

    @Test
    internal func `REQ-SEC-2 each manifest pins its packages at P-VER-7 to P-VER-11`() throws {
        let packages = try Self.packagesWithRemoteDependencies()
        #expect(packages.count == 4)
        for package in packages {
            for dependency in package.dependencies {
                let version = GateConstants.pinnedPackages[dependency.identity]
                #expect(version != nil, "\(package.folder) adds \(dependency.identity)")
                let allowed = version.map { pinned in
                    Self.allowedRequirements(of: dependency.identity, at: pinned)
                }
                #expect(
                    allowed?.contains(dependency.requirement) == true,
                    "\(package.folder) asks for \(dependency.identity) \(dependency.requirement)")
            }
        }
    }

    @Test
    internal func `REQ-SEC-2 each resolved-versions file fixes the versions of P-VER-7 to -11`()
        throws
    {
        let paths = try Self.resolvedFiles()
        #expect(paths.count == 6)
        for path in paths {
            let versions = try Self.resolvedVersions(of: path)
            #expect(!versions.isEmpty, "\(path) fixes nothing")
            for (identity, version) in versions {
                #expect(
                    GateConstants.pinnedPackages[identity] == version,
                    "\(path) fixes \(identity) at \(version)")
            }
        }
    }

    @Test(.enabled(if: DataLicensesTests.isRepository))
    internal func `REQ-SEC-2 each resolved-versions file is in git`() throws {
        let tracked = Set(try Self.trackedFiles())
        for path in try Self.resolvedFiles() {
            #expect(tracked.contains(path), "\(path) is not in git")
        }
    }

    @Test
    internal func `REQ-SEC-2 the check reads a manifest's requirements as written`() {
        let manifest = """
            .package(url: "https://github.com/groue/GRDB.git", .upToNextMinor(from: "7.12.1")),
            .package(url: "https://github.com/apple/swift-argument-parser.git", "1.8.2"..<"1.9.0"),
            .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "604.0.0")
            .package(path: "../PronounceKit"),
            """
        let found = Self.remoteDependencies(in: manifest)
        #expect(found.map(\.identity) == ["grdb", "swift-argument-parser", "swift-syntax"])
        #expect(
            found.map(\.requirement) == [
                ".upToNextMinor(from: \"7.12.1\")", "\"1.8.2\"..<\"1.9.0\"", "exact: \"604.0.0\"",
            ])
        // A widened requirement, or swift-syntax not exact, is refused.
        let allowed = Self.allowedRequirements(of: "grdb.swift", at: "7.12.1")
        #expect(!allowed.contains("from: \"7.0.0\""))
        #expect(allowed.contains("\"7.12.1\"..<\"7.13.0\""))
        #expect(
            Self.allowedRequirements(of: "swift-syntax", at: "604.0.0") == ["exact: \"604.0.0\""])
    }

    @Test(.enabled(if: DataLicensesTests.isRepository))
    internal func `REQ-SEC-1 git holds no secret and no secrets file`() throws {
        let files = try Self.trackedFiles()
        #expect(files.count > 1)
        let names = try Regex(Self.secretFilePattern)
        let secret = try NSRegularExpression(pattern: Self.secretPattern)
        for path in files {
            #expect(
                path.hasSuffix(Self.secretsExample) || !path.contains(names),
                "git holds \(path)")
            // A file that is not UTF-8 text, such as the dictionary, holds no key a person
            // could have pasted.
            let url = RepositoryRulesTests.root.appendingPathComponent(path)
            let isClean = autoreleasepool {
                (try? String(contentsOf: url, encoding: .utf8))
                    .map { !Self.holds($0, secret) } ?? true
            }
            #expect(isClean, "\(path) holds what looks like a key or a token")
        }
    }

    @Test
    internal func `REQ-SEC-1 the scan sees each kind of secret`() throws {
        // Built from parts, so that this file holds no match of its own.
        let letters = String(repeating: "A", count: 40)
        // The first letters of `letters`.
        func run(_ count: Int) -> String { String(letters.prefix(count)) }
        var samples: [String] = ["-----BEGIN " + "RSA PRIVATE KEY-----"]
        samples.append("AKIA" + run(16))
        samples.append("ghp_" + run(36))
        samples.append("github_pat_" + run(22))
        samples.append("sk-" + "ant-" + run(30))
        samples.append("sk-" + run(24))
        samples.append("xoxb-" + run(12))
        samples.append("AIza" + run(35))
        samples.append("hf_" + run(34))
        let secret = try NSRegularExpression(pattern: Self.secretPattern)
        for sample in samples {
            #expect(Self.holds(sample, secret), "not seen: \(sample)")
        }
        let left = ["risk-free", "task-list-of-the-week", "AKIA", "ghp_short", "skip-this"]
        for sample in left {
            #expect(!Self.holds(sample, secret), "taken wrongly: \(sample)")
        }
        let names = try Regex(Self.secretFilePattern)
        for path in [".env", "App/.env.local", "keys/dev.p8", "cert.pem"] {
            #expect(path.contains(names), "not seen: \(path)")
        }
        for path in ["docs/environment.md", ".envrc.md", "App/Env.swift"] {
            #expect(!path.contains(names), "taken wrongly: \(path)")
        }
    }
}
