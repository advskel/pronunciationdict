import Foundation
import PronounceStore

/// The dictionary, opened read-only, with its sources in rank order (REQ-DB-1, REQ-READ-4).
public struct OpenedDictionary: Sendable {
    /// Where the lookup reads its entries.
    public let reader: any EntryReading

    /// Every source, in rank order, for the names shown on cards (REQ-UI-12).
    public let sources: [DictionarySource]

    /// The dictionary's data version, shown in About (REQ-READ-5, REQ-UI-20).
    public let dataVersion: String

    /// Wraps an opened dictionary.
    ///
    /// - Parameters:
    ///   - reader: Where the lookup reads its entries.
    ///   - sources: Every source, in rank order.
    ///   - dataVersion: The dictionary's data version.
    public init(reader: any EntryReading, sources: [DictionarySource], dataVersion: String = "") {
        self.reader = reader
        self.sources = sources
        self.dataVersion = dataVersion
    }

    /// Opens the dictionary read-only and reads its sources, off the main actor (REQ-ARCH-5,
    /// REQ-READ-5).
    ///
    /// - Parameter url: The file, or nil when the app bundle has none.
    /// - Returns: The dictionary, or the problem that stops its use (REQ-DB-3, D-130); nil when
    ///   the opening was cancelled, which says nothing about the file (R1-10).
    @concurrent
    public static func open(url: URL?) async -> Result<Self, DictionaryProblem>? {
        guard let url else {
            return .failure(.missingOrDamaged)
        }
        do throws(DictionaryReadError) {
            let opened = try DictionaryReader(url: url)
            return .success(
                Self(
                    reader: opened,
                    sources: try await opened.sources(),
                    dataVersion: opened.facts.dataVersion
                ))
        } catch {
            return DictionaryProblem(error).map(Result.failure)
        }
    }
}
