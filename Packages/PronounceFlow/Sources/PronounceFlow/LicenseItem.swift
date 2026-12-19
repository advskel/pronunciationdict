/// One row of Licenses: a bundled package or data source and the file of its license text
/// (REQ-UI-20, REQ-LIC-4, D-257).
public struct LicenseItem: Sendable, Hashable {
    /// The rows, in order (D-257).
    ///
    /// This app's code, the packages in the app, then the data sources with a license text in
    /// `licenses/`, in rank order (P-SRC). The public-domain sources have none and are credited on
    /// Data Sources.
    public static let all: [Self] = [
        Self(name: nil, fileName: "LICENSE"),
        Self(name: "GRDB", fileName: "GRDB.txt"),
        // D-281: the small model's weights ship with its package, and its row says so.
        Self(name: "swift-bart-g2p", fileName: "swift-bart-g2p.txt", bundlesWeights: true),
        Self(name: "Wikipedia", fileName: "Wikipedia.txt"),
        Self(name: "Misaki", fileName: "Misaki.txt"),
        Self(name: "Wiktionary", fileName: "Wiktionary.txt"),
        Self(name: "AmEPD", fileName: "AmEPD.txt"),
        Self(name: "CMUdict", fileName: "CMUdict.txt"),
        Self(name: "wordfreq", fileName: "wordfreq.txt"),
    ]

    /// The item's own name; nil for this app's code, whose name is a screen text.
    public let name: String?

    /// The file of the license text in the app bundle, as in the repository: `LICENSE` at its
    /// root, the others in `licenses/` (D-62).
    public let fileName: String

    /// Whether the item ships model weights that its row names (`09` §2, D-281).
    public let bundlesWeights: Bool

    /// The name the row shows.
    public var title: String {
        name ?? String(localized: DisplayTexts.appCode)
    }

    /// The line under the name: for swift-bart-g2p, its bundled weights and their source
    /// (D-281); nil for the others.
    public var detail: String? {
        bundlesWeights ? String(localized: DisplayTexts.bundledWeights) : nil
    }

    /// Makes a row.
    ///
    /// - Parameters:
    ///   - name: The item's name, or nil for this app's code.
    ///   - fileName: The file of its license text.
    ///   - bundlesWeights: Whether it ships model weights that its row names.
    private init(name: String?, fileName: String, bundlesWeights: Bool = false) {
        self.name = name
        self.fileName = fileName
        self.bundlesWeights = bundlesWeights
    }
}
