import Foundation
import Testing

@testable import PronounceGate

/// Tests that the app, and every package it links, holds no networking or logging code
/// (REQ-ARCH-4, REQ-PRIV-3, REQ-PRIV-6), by scanning their Swift code (R1-6, R3-9).
internal struct PrivacyScanTests {
    /// What reaches the network from Swift (REQ-ARCH-4, REQ-PRIV-3, R1-6, R3-9).
    ///
    /// The URL loading system and its relatives, the Network framework, web views, CloudKit, remote
    /// images, players of a URL's media, and Foundation's own ways of reading a URL: its `lines`
    /// and `resourceBytes`, and a type made from the contents of any URL, such as
    /// `Data(contentsOf:)`. The last cannot tell a remote URL from a file's, so each read of a
    /// local file is named in `localReads`. An import of one declaration, such as `import class
    /// WebKit.WKWebView`, counts as its module's (R4-20).
    private static let networkingPattern =
        #"URLSession|URLRequest|NSURLConnection|NWConnection|CFNetwork|WKWebView|"#
        + #"import\s+((class|struct|enum|protocol|typealias|func|var|let)\s+)?"#
        + #"(Network|WebKit|CloudKit)(?!\w)|AsyncImage|\.(lines|resourceBytes)(?!\w)|"#
        + #"\b(AVPlayer|AVPlayerItem|AVURLAsset|AVAsset)\s*\(\s*url:|"#
        + #"(^|\W)[A-Z]\w*\s*\(\s*contentsOf:|\.init\s*\(\s*contentsOf:"#

    /// The app's reads of a URL's contents that read a file of its own bundle, never the network.
    ///
    /// Each line as it stands, trimmed, by the file's path from the repository's folder. A new read
    /// of a file is added here after a look at where its URL comes from (R3-9).
    private static let localReads = [
        // The URL is `Bundle.main.url(forResource:withExtension:)`'s (REQ-LIC-4).
        "App/LicenseTextScreen.swift": [
            #"return (try? String(contentsOf: url, encoding: .utf8)) ?? """#
        ],
        // D-294: the URL is `Bundle.main.url(forResource:withExtension:)`'s, in a Debug build.
        "App/EvaluationScreen.swift": [
            #"let text = try? String(contentsOf: url, encoding: .utf8)"#
        ],
    ]

    /// What writes text to a log or to a crash report: printing, the system's logs, the standard
    /// output and error streams, and a fatal error, precondition, or assertion whose message holds
    /// interpolated text (REQ-PRIV-6, R1-6, R4-20).
    private static let loggingPattern =
        #"\b(print|debugPrint|NSLog|os_log|dump|fputs|syslog)\(|\bLogger\b|import\s+os(?!\w)|"#
        + #"OSLog|"#
        + #"standardError|standardOutput|"#
        + #"\b(fatalError|precondition|preconditionFailure|assert|assertionFailure)\("#
        + #"[^\n]*"[^"\n]*\\\("#

    /// One sample of each alternative of the two patterns, which the scans must see (R1-6).
    private static let samplesTheScansSee = [
        "let s = URLSession.shared", "var r = URLRequest(url: u)", "NSURLConnection(request: r)",
        "NWConnection(host: h, port: p)", "CFNetworkCopySystemProxySettings()",
        "import  Network", "import WebKit", "import CloudKit", "AsyncImage(url: u)",
        "Data(contentsOf: URL(string: s)!)", "for try await line in url.lines {",
        "let (bytes, _) = try await URL(string: s)!.resourceBytes",
        "String(contentsOf: remoteURL, encoding: .utf8)", "try? Data(contentsOf: remote)",
        "self.init(contentsOf: u)", "NSData (contentsOf: u)",
        "let first = url.lines.makeAsyncIterator()", "Foundation.Data(contentsOf: u)",
        "print(query)", "debugPrint(query)",
        "NSLog(query)", "os_log(query)", "dump(query)", "fputs(query, stderr)",
        "syslog(3, query)", "let l = Logger()", "import os", "import os.log", "import OSLog",
        "FileHandle.standardError.write(d)", #"fatalError("no \(query)")"#,
        #"preconditionFailure("no \(query)")"#, #"assertionFailure("no \(query)")"#,
        // R4-20: a web view imported by class, standard output, a precondition's or an
        // assertion's message, and a player of a URL.
        "import class WebKit.WKWebView", "let view = WKWebView()",
        "import struct Network.NWEndpoint", "FileHandle.standardOutput.write(d)",
        #"precondition(ok, "no \(query)")"#, #"assert(list.isEmpty, "had \(list)")"#,
        "let player = AVPlayer(url: u)", "AVURLAsset(url: u)", "AVPlayerItem (url: u)",
    ]

    /// Code like the scans' samples that they must not take for networking or logging.
    private static let samplesTheScansLeave = [
        "import NetworkStatus", "fingerprint(x)", #"fatalError("unreachable")"#,
        "keys.append(contentsOf: more)", "list.insert(contentsOf: more, at: 0)",
        "let n = headlines.count", "text.linesOfCode", "Data(count: 4)",
        "keys.appendSorted(contentsOf: more)", #"precondition(ok, "positive")"#,
        #"assert(list.isEmpty)"#, "assertEqual(a, b)", "import NetworkKit",
        "AVPlayer(playerItem: item)",
    ]

    /// The Swift files of the app and of every package the Xcode project links, read from the
    /// project file, so that a package linked later is scanned too (R1-6).
    ///
    /// - Returns: Each file's path.
    /// - Throws: An error if the project file or a folder cannot be read.
    private static func appFiles() throws -> [String] {
        let project = try RepositoryRulesTests.text(
            of: "PronunciationDict.xcodeproj/project.xcproj")
        let linked = project.matches(of: #/"path": "(Packages/[A-Za-z]+)"/#).map { match in
            "\(match.1)/Sources"
        }
        let folders = ["App"] + Set(linked).sorted()
        return try SourceFiles.swiftFiles(
            under: folders.map { RepositoryRulesTests.root.appendingPathComponent($0).path })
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

    /// The lines of the app's files that match the networking pattern, leaving out the reads of
    /// local files that `localReads` names.
    ///
    /// - Returns: Each line found, as its file's path, its number, and its text.
    /// - Throws: An error if a file cannot be read or the pattern is not valid.
    private static func networkingLines() throws -> [String] {
        let expression = try Regex(networkingPattern)
        let prefix = RepositoryRulesTests.root.path + "/"
        var found: [String] = []
        for file in try appFiles() {
            let path = file.hasPrefix(prefix) ? String(file.dropFirst(prefix.count)) : file
            let allowed = localReads[path] ?? []
            let lines = try String(contentsOfFile: file, encoding: .utf8)
                .split(separator: "\n", omittingEmptySubsequences: false)
            for (index, line) in lines.enumerated() where line.contains(expression) {
                let text = line.trimmingCharacters(in: .whitespaces)
                if !allowed.contains(text) {
                    found.append("\(path):\(index + 1): \(text)")
                }
            }
        }
        return found
    }

    @Test
    internal func `REQ-ARCH-4 the app has no networking code`() throws {
        #expect(try Self.appFiles().count > 1)
        let found = try Self.networkingLines()
        #expect(found.isEmpty, "\(found)")
    }

    @Test
    internal func `REQ-ARCH-4 each local read the scan leaves out is still in its file (R3-9)`()
        throws
    {
        let expression = try Regex(Self.networkingPattern)
        for (path, lines) in Self.localReads {
            let code = try RepositoryRulesTests.text(of: path)
            for line in lines {
                #expect(line.contains(expression), "the scan would not see \(line)")
                #expect(code.contains(line), "\(path) no longer has \(line)")
            }
        }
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
    internal func `D-357 the app carries a privacy manifest that declares its settings alone`()
        throws
    {
        // App/ is a synchronized folder of the app target, so the file lands in the app bundle.
        let url = RepositoryRulesTests.root.appendingPathComponent("App/PrivacyInfo.xcprivacy")
        let data = try Data(contentsOf: url)
        let manifest = try #require(
            try PropertyListSerialization.propertyList(from: data, format: nil)
                as? [String: Any])
        #expect(manifest["NSPrivacyTracking"] as? Bool == false)
        // REQ-USR-5: the speaking speed is the app's own, kept in `UserDefaults` for it alone.
        let used = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        #expect(
            used.map { $0["NSPrivacyAccessedAPIType"] as? String } == [
                "NSPrivacyAccessedAPICategoryUserDefaults"
            ])
        #expect(used.first?["NSPrivacyAccessedAPITypeReasons"] as? [String] == ["CA92.1"])
        for key in ["NSPrivacyTrackingDomains", "NSPrivacyCollectedDataTypes"] {
            let list = manifest[key] as? [Any]
            #expect(list?.isEmpty == true, "\(key) is \(String(describing: manifest[key]))")
        }
        #expect(manifest.count == 4)
        let project = try RepositoryRulesTests.text(
            of: "PronunciationDict.xcodeproj/project.xcproj")
        #expect(project.contains(#"{ "kind": "folder", "path": "App", "target-membership""#))
        #expect(!project.contains("PrivacyInfo"))
    }

    @Test
    internal func `REQ-PRIV-4 the privacy policy is PRIVACY.md at the root, where About links`()
        throws
    {
        let policy = try RepositoryRulesTests.text(of: "PRIVACY.md")
        // D-374: it names the issues as the contact; D-250: About's link is this file on main.
        #expect(policy.contains("https://github.com/advskel/pronunciationdict/issues"))
        let constants = try RepositoryRulesTests.text(
            of: "Packages/PronounceFlow/Sources/PronounceFlow/FlowConstants.swift")
        #expect(
            constants.contains("https://github.com/advskel/pronunciationdict/blob/main/PRIVACY.md")
        )
        // REQ-PRIV-1 to -3: it says the app collects nothing and makes no request of its own.
        #expect(policy.contains("collects no data"))
        #expect(policy.contains("no network requests of its own"))
    }
}
