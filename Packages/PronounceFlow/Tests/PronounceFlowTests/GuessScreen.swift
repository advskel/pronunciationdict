import Foundation
import PronounceFallback
import PronounceStore
import Testing

@testable import PronounceFlow

/// What the tests of guesses on the screen's state share.
@MainActor
internal enum GuessScreen {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    private static let start =
        ISO8601DateFormatter().date(from: "2026-12-18T14:03:22Z") ?? .distantPast

    /// The stand-in small model's answers, in Misaki notation.
    private static let answers = ["zxqvort": "zˈikvˌɔɹt", "blorf": "blˈɔɹf"]

    /// How many turns a test gives other tasks to show that nothing more happens.
    internal static let settleTurns = 1_000

    /// How many turns `until` gives other tasks before giving up.
    private static let waitTurns = 100_000

    /// A new, empty folder's `user.sqlite`.
    ///
    /// - Returns: The file's place.
    internal static func newFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("PronounceFlowAppleTests-\(UUID().uuidString)")
            .appendingPathComponent("user.sqlite")
    }

    /// Deletes a test's folder.
    ///
    /// - Parameter url: The file whose folder goes.
    internal static func remove(_ url: URL) {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    /// The small model on a stand-in.
    ///
    /// - Parameter log: Where the words it is given are logged.
    /// - Returns: The engine.
    internal static func smallModel(log: WordLog) -> SmallModelEngine {
        SmallModelEngine { StubPredictor(answers, log: log) }
    }

    /// A model on the fixture dictionary, keeping its data in a file, started.
    ///
    /// - Parameters:
    ///   - url: The data's file.
    ///   - engines: The engines of step 7.
    /// - Returns: The model.
    internal static func started(at url: URL, engines: [any FallbackEngine]) async -> SearchModel {
        let data = UserData(clock: WallClock { start }) { UserStore.open(url: url) }
        let model = SearchModel(
            userData: data,
            clock: FlowClock(ManualClock()),
            fallback: Fallback(engines: engines)
        ) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        return model
    }

    /// The cards a model shows.
    ///
    /// - Parameter model: The model.
    /// - Returns: The cards; none when it shows none.
    internal static func cards(_ model: SearchModel) -> [EntryCard] {
        guard case .cards(let cards, _) = model.content else {
            return []
        }
        return cards
    }

    /// The pronunciations of each card a model shows.
    ///
    /// - Parameter model: The model.
    /// - Returns: Each card's pronunciations' IPA.
    internal static func shown(_ model: SearchModel) -> [[String]] {
        cards(model).map { $0.pronunciations.map(\.ipa) }
    }

    /// Waits, without real time, until a condition holds.
    ///
    /// - Parameter condition: The condition.
    internal static func until(_ condition: () -> Bool) async {
        for _ in 0..<waitTurns where !condition() {
            await Task.yield()
        }
        #expect(condition())
    }
}
