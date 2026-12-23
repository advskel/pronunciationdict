import Foundation
import SwiftParser
import SwiftSyntax
import Testing

@testable import PronounceGate

/// Tests of the app's name, accent color, texts, and motion (`06` §5, §9, REQ-UI-4,
/// REQ-A11Y-3, REQ-A11Y-4), read from the repository's own files.
internal struct AppLookRulesTests {
    /// The accent color's file (REQ-UI-27).
    private static let accentPath = "App/Assets.xcassets/AccentColor.colorset/Contents.json"

    /// The app's project file.
    private static let projectPath = "PronunciationDict.xcodeproj/project.xcproj"

    /// The eight bytes that begin every PNG file.
    private static let pngSignature = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])

    /// Where a PNG's color type is: the signature (8), the IHDR chunk's length and name (8),
    /// its width and height (8), and its bit depth (1).
    private static let pngColorTypeOffset = 25

    /// The PNG color type of RGB without alpha.
    private static let pngRGB: UInt8 = 2

    /// The backgrounds the accent color stands on in light appearance: the plain background, and
    /// the grouped list's background (iOS's systemBackground and systemGroupedBackground).
    private static let lightBackgrounds: [[Double]] = [
        [1, 1, 1], [242, 242, 247].map { $0 / 255 },
    ]

    /// The backgrounds in dark appearance: the plain background, and the grouped list's rows
    /// and its raised rows (systemBackground, secondarySystemGroupedBackground,
    /// tertiarySystemGroupedBackground).
    private static let darkBackgrounds: [[Double]] = [
        [0, 0, 0], [28, 28, 30].map { $0 / 255 }, [44, 44, 46].map { $0 / 255 },
    ]

    /// The SwiftUI calls whose first unlabeled argument, or `prompt`, is text the screen shows or
    /// VoiceOver says (REQ-UI-4, R4-21).
    private static let textCalls: Set<String> = [
        "Text", "Label", "Button", "Toggle", "Link", "Section", "Menu", "ShareLink",
        "LabeledContent", "TextField", "SecureField", "NavigationLink", "ProgressView",
        "ContentUnavailableView", "Picker", "DisclosureGroup", "Stepper", "GroupBox",
        "navigationTitle", "navigationBarTitle", "accessibilityLabel", "accessibilityHint",
        "accessibilityValue", "accessibilityInputLabels", "help", "badge", "alert",
        "confirmationDialog", "searchable",
    ]

    /// What makes motion in SwiftUI (REQ-A11Y-4).
    private static let motionPattern =
        #"withAnimation|\.animation\(|\.transition\(|matchedGeometryEffect|symbolEffect|"#
        + #"phaseAnimator|keyframeAnimator|contentTransition"#

    /// The light and the dark color of a color set, as an Xcode asset catalog writes them.
    ///
    /// - Parameter data: The color set's `Contents.json`.
    /// - Returns: Each color's red, green, and blue, from 0 to 1, by whether it is the dark one.
    /// - Throws: An error if the file is not JSON.
    private static func colors(in data: Data) throws -> [Bool: [Double]] {
        let root = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let entries = root?["colors"] as? [[String: Any]] ?? []
        var found: [Bool: [Double]] = [:]
        for entry in entries {
            let appearances = entry["appearances"] as? [[String: String]] ?? []
            let isDark = appearances.contains { $0["value"] == "dark" }
            let color = entry["color"] as? [String: Any]
            let components = color?["components"] as? [String: String] ?? [:]
            found[isDark] = ["red", "green", "blue"].map { channel(components[$0] ?? "") }
        }
        return found
    }

    /// A color channel from an asset catalog's component.
    ///
    /// - Parameter text: The component: hexadecimal ("0x4A") or a fraction ("0.290").
    /// - Returns: The channel, from 0 to 1.
    private static func channel(_ text: String) -> Double {
        if text.hasPrefix("0x"), let value = Int(text.dropFirst(2), radix: 16) {
            return Double(value) / 255
        }
        return Double(text) ?? -1
    }

    /// A color's relative luminance, as WCAG 2 computes it.
    ///
    /// - Parameter rgb: Red, green, and blue in sRGB, each from 0 to 1.
    /// - Returns: The luminance.
    private static func luminance(_ rgb: [Double]) -> Double {
        let linear = rgb.map { value in
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }

    /// The contrast of two colors, as WCAG 2 computes it.
    ///
    /// - Parameters:
    ///   - first: One color.
    ///   - second: The other.
    /// - Returns: The ratio, from 1 to 21.
    private static func contrast(_ first: [Double], _ second: [Double]) -> Double {
        let (one, two) = (luminance(first), luminance(second))
        return (max(one, two) + 0.05) / (min(one, two) + 0.05)
    }

    /// Finds text the screen shows straight from a string literal: a call of `textCalls` whose
    /// text argument holds a literal, such as `Text("Hello")` (R4-21).
    ///
    /// - Parameter source: Swift code.
    /// - Returns: Each such call, as written.
    private static func literalTexts(in source: String) -> [String] {
        let finder = LiteralTextFinder(calls: textCalls)
        finder.walk(Parser.parse(source: source))
        return finder.found
    }

    /// The app's Swift files, by path from the repository's folder, with their text.
    ///
    /// - Returns: The files.
    /// - Throws: An error if the folder or a file cannot be read.
    private static func appFiles() throws -> [(String, String)] {
        let folder = RepositoryRulesTests.root.appendingPathComponent("App")
        return try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
            .map { ("App/\($0)", try RepositoryRulesTests.text(of: "App/\($0)")) }
    }

    @Test
    internal func `P-VER-13 the app is called Say Me on the home screen (D-327)`() throws {
        let project = try RepositoryRulesTests.text(of: Self.projectPath)
        let setting = "\"INFOPLIST_KEY_CFBundleDisplayName\": \"\(GateConstants.appName)\""
        // The app target's one setting, which Debug and Release share, and no other name.
        #expect(project.components(separatedBy: setting).count - 1 == 1)
        #expect(
            project.components(separatedBy: "INFOPLIST_KEY_CFBundleDisplayName").count - 1 == 1)
    }

    @Test
    internal func `REQ-UI-26 the app has its icon, in light, dark, and tinted (D-328)`() throws {
        let project = try RepositoryRulesTests.text(of: Self.projectPath)
        #expect(project.contains("\"ASSETCATALOG_COMPILER_APPICON_NAME\": \"AppIcon\""))
        let icons = try RepositoryRulesTests.text(
            of: "App/Assets.xcassets/AppIcon.appiconset/Contents.json")
        for file in ["AppIcon.png", "AppIcon-Dark.png", "AppIcon-Tinted.png"] {
            #expect(icons.contains("\"\(file)\""))
            let path = "App/Assets.xcassets/AppIcon.appiconset/\(file)"
            #expect(
                FileManager.default.fileExists(atPath: RepositoryRulesTests.root.path + "/" + path))
        }
    }

    @Test
    internal func `REQ-PRIV-3 the app declares no encryption of its own, for export (M22)`()
        throws
    {
        // The app makes no network request and encrypts nothing (REQ-PRIV-3), so App Store
        // Connect asks no export question for each build.
        let project = try RepositoryRulesTests.text(of: Self.projectPath)
        #expect(project.contains("\"INFOPLIST_KEY_ITSAppUsesNonExemptEncryption\": \"NO\""))
    }

    @Test
    internal func `REQ-UI-26 the icons have no alpha channel, which App Store Connect refuses`()
        throws
    {
        // M22: a PNG's color type is the byte after the width, height, and bit depth in its
        // IHDR chunk; 2 is RGB, while 4 and 6 carry alpha.
        for file in ["AppIcon.png", "AppIcon-Dark.png", "AppIcon-Tinted.png"] {
            let path = "App/Assets.xcassets/AppIcon.appiconset/\(file)"
            let data = try Data(contentsOf: RepositoryRulesTests.root.appendingPathComponent(path))
            #expect(data.count > Self.pngColorTypeOffset, "\(file) is too short")
            #expect(data.prefix(Self.pngSignature.count) == Self.pngSignature, "\(file)")
            #expect(data[Self.pngColorTypeOffset] == Self.pngRGB, "\(file) has an alpha channel")
        }
    }

    @Test
    internal func `P-UI-1 the accent color stands out from each background (REQ-A11Y-3)`()
        throws
    {
        let data = try Data(
            contentsOf: RepositoryRulesTests.root.appendingPathComponent(Self.accentPath))
        let colors = try Self.colors(in: data)
        let light = try #require(colors[false])
        let dark = try #require(colors[true])
        for channel in light + dark {
            #expect((0...1).contains(channel))
        }
        for background in Self.lightBackgrounds {
            #expect(Self.contrast(light, background) >= GateConstants.accentContrast)
        }
        for background in Self.darkBackgrounds {
            #expect(Self.contrast(dark, background) >= GateConstants.accentContrast)
        }
    }

    @Test
    internal func `P-UI-1 the contrast is WCAG 2's`() {
        // Black on white is 21:1, a color on itself 1:1, and mid gray on white about 3.95:1.
        #expect(abs(Self.contrast([0, 0, 0], [1, 1, 1]) - 21) < 0.001)
        #expect(Self.contrast([0.3, 0.4, 0.5], [0.3, 0.4, 0.5]) == 1)
        let gray = Self.channel("0x80")
        #expect(abs(Self.contrast([gray, gray, gray], [1, 1, 1]) - 3.95) < 0.01)
        #expect(Self.channel("0.5") == 0.5)
    }

    @Test
    internal func `REQ-UI-4 the app shows no text from a string literal`() throws {
        for (path, source) in try Self.appFiles() {
            #expect(Self.literalTexts(in: source).isEmpty, "in \(path)")
        }
    }

    @Test
    internal func `REQ-UI-4 the literal-text scan sees each kind of call`() {
        let seen = [
            #"Text("Hello")"#, #"Button("Go") { }"#, #"view.navigationTitle("Title")"#,
            #"x.accessibilityLabel("IPA")"#, #"Label("Star", systemImage: "star")"#,
            #"Section("Heading") { }"#,
            // R4-21: reviewer 1's eleven calls, and a literal that is part of the text.
            #"NavigationLink("About") { AboutScreen() }"#, #"ProgressView("Loading")"#,
            #"TextField("Word or name", text: $query)"#, #"Picker("Voice", selection: $v) { }"#,
            #"DisclosureGroup("More") { }"#,
            #"ContentUnavailableView("No favorites yet", systemImage: "star")"#,
            #"view.searchable(text: $query, prompt: "Word or name")"#,
            #"Text(isOn ? "On" : "Off")"#, #"view.badge("New")"#,
            #"view.navigationBarTitle("Title")"#, #"view.accessibilityInputLabels(["Listen"])"#,
            #"Text("a" + b)"#,
        ]
        for sample in seen {
            #expect(Self.literalTexts(in: sample).count == 1, "\(sample)")
        }
        let left = [
            #"Text(verbatim: "x")"#, "Text(DisplayTexts.hint)", #"Image(systemName: "star")"#,
            #"Label { Text(x) } icon: { Image(systemName: "star") }"#,
            #"Label(title, systemImage: "star")"#, #"Text(DisplayTexts.text(for: "key"))"#,
            #"view.searchable(text: $query, prompt: DisplayTexts.hint)"#,
        ]
        for sample in left {
            #expect(Self.literalTexts(in: sample).isEmpty, "\(sample)")
        }
    }

    @Test
    internal func `REQ-A11Y-4 any motion in the app follows Reduce Motion`() throws {
        let motion = try Regex(Self.motionPattern)
        #expect("x.animation(.default, value: y)".contains(motion))
        #expect("withAnimation { y = 1 }".contains(motion))
        #expect(!"Text(x)".contains(motion))
        for (path, source) in try Self.appFiles() where source.contains(motion) {
            // A file that moves anything reads the setting, and its motion depends on it.
            #expect(source.contains("accessibilityReduceMotion"), "in \(path)")
        }
    }

    @Test
    internal func `P-UI-1 no button or link label is drawn at part of the accent (R4-35)`()
        throws
    {
        // The contrast test above computes the full accent, the color a button's or a link's
        // label then takes; a hierarchical style would draw it at part strength (REQ-A11Y-3).
        for (path, source) in try Self.appFiles() {
            let found = ViewRuleScan.faintLabels(in: source)
            #expect(found.isEmpty, "in \(path): \(found)")
        }
        let seen = [
            "Button(action: a) { Text(x).foregroundStyle(.secondary) }",
            "Button { a() } label: { Text(x) }.foregroundStyle(.tertiary)",
            "Link(destination: u) { Text(x).foregroundStyle(.secondary) }",
            """
            struct V { var line: some View { Text(x).foregroundStyle(.secondary) }
            var body: some View { Button(action: a) { line } } }
            """,
        ]
        for sample in seen {
            #expect(ViewRuleScan.faintLabels(in: sample).count == 1, "\(sample)")
        }
        let left = [
            "Button(action: a) { Text(x) }", "Text(x).foregroundStyle(.secondary)",
            "Button { Text(x).foregroundStyle(.secondary) } label: { Text(y) }",
        ]
        for sample in left {
            #expect(ViewRuleScan.faintLabels(in: sample).isEmpty, "\(sample)")
        }
    }

    @Test
    internal func `REQ-UI-15 a button that shares a row with other views has a style (R4-37)`()
        throws
    {
        // In a List, a row's one button with the default style takes a tap anywhere on the row,
        // so a tap on the correction sentence would run "Search instead".
        for (path, source) in try Self.appFiles() {
            let found = ViewRuleScan.sharedRowButtons(in: source)
            #expect(found.isEmpty, "in \(path): \(found)")
        }
        let seen = [
            "VStack { Text(a); Button { b() } label: { Text(c) } }",
            "HStack { if x { Text(a) } else { Button(action: b) { Text(c) } }; Text(d) }",
        ]
        for sample in seen {
            #expect(ViewRuleScan.sharedRowButtons(in: sample).count == 1, "\(sample)")
        }
        let left = [
            "VStack { Text(a); Button { b() } label: { Text(c) }.buttonStyle(.borderless) }",
            "VStack { Button { b() } label: { Text(c) } }",
        ]
        for sample in left {
            #expect(ViewRuleScan.sharedRowButtons(in: sample).isEmpty, "\(sample)")
        }
    }

    @Test
    internal func `REQ-UI-17 a row's tap area spans the row's width (R4-38)`() throws {
        // D-335: a tap anywhere on a Favorites row opens it, at every text size.
        for (path, source) in try Self.appFiles() {
            let found = ViewRuleScan.narrowTapAreas(in: source)
            #expect(found.isEmpty, "in \(path): \(found)")
        }
        #expect(ViewRuleScan.narrowTapAreas(in: "row(item).contentShape(Rectangle())").count == 1)
        #expect(
            ViewRuleScan.narrowTapAreas(
                in: "row(item).frame(maxWidth: 200).contentShape(Rectangle())"
            ).count == 1)
        #expect(
            ViewRuleScan.narrowTapAreas(
                in: "row(item).frame(maxWidth: .infinity, alignment: .leading)"
                    + ".contentShape(Rectangle())"
            ).isEmpty)
        // D-439: an icon button takes taps a little around its icon, not on the whole row.
        #expect(
            ViewRuleScan.narrowTapAreas(
                in: "Label(x, systemImage: y).labelStyle(.iconOnly).padding(12).contentShape(.rect)"
            ).isEmpty)
        #expect(
            ViewRuleScan.narrowTapAreas(in: "row(item).padding(12).contentShape(.rect)").count == 1)
    }
}
