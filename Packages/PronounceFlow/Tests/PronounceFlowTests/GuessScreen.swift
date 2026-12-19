import Foundation
import PronounceFallback
import PronounceStore
import Testing

@testable import PronounceFlow

/// What the tests of guesses on the screen's state share.
@MainActor
internal enum GuessScreen {
    /// A fixed time, December 18, 2026, 14:03:22 UTC.
    nonisolated private static let start =
        ISO8601DateFormatter().date(from: "2026-12-18T14:03:22Z") ?? .distantPast

    /// The stand-in small model's answers, in Misaki notation.
    nonisolated private static let answers = ["zxqvort": "zˈikvˌɔɹt", "blorf": "blˈɔɹf"]

    /// How many turns a test gives other tasks to show that nothing more happens.
    internal static let settleTurns = 10_000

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
        await started(at: url, engines: engines, clock: ManualClock())
    }

    /// A model on the fixture dictionary, keeping its data in a file, started, on a clock the
    /// test moves.
    ///
    /// - Parameters:
    ///   - url: The data's file.
    ///   - engines: The engines of step 7.
    ///   - clock: The clock of the pause before suggestions.
    /// - Returns: The model.
    internal static func started(
        at url: URL, engines: [any FallbackEngine], clock: ManualClock
    ) async -> SearchModel {
        await started(at: url, engines: engines, clock: clock, time: WallClock { start })
    }

    /// A model on the fixture dictionary, keeping its data in a file, started, with its own
    /// time of day.
    ///
    /// - Parameters:
    ///   - url: The data's file.
    ///   - engines: The engines of step 7.
    ///   - clock: The clock of the pause before suggestions.
    ///   - time: The time of day of each search and favorite.
    /// - Returns: The model.
    internal static func started(
        at url: URL, engines: [any FallbackEngine], clock: ManualClock, time: WallClock
    ) async -> SearchModel {
        let data = UserData(clock: time) { UserStore.open(url: url) }
        let model = SearchModel(
            userData: data,
            clock: FlowClock(clock),
            fallback: Fallback(engines: engines)
        ) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        return model
    }

    /// The store of a test's file, to read what a model kept there.
    ///
    /// - Parameter url: The data's file.
    /// - Returns: The store.
    /// - Throws: An issue when the file cannot be opened.
    internal static func store(at url: URL) throws -> UserStore {
        try #require(UserStore.open(url: url))
    }

    /// Gives other tasks turns, without real time, to show that nothing more happens.
    internal static func settle() async {
        for _ in 0..<settleTurns {
            await Task.yield()
        }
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

    /// Waits for a task to end, giving up with an issue after a bound, so that a test whose
    /// rule broke fails instead of waiting for good (R3-27).
    ///
    /// - Parameter task: The task; nil counts as ended.
    internal static func finished(_ task: Task<Void, Never>?) async {
        guard let task else {
            return
        }
        let ended = ChangeCount()
        Task {
            await task.value
            ended.add()
        }
        await TestWait.until("a task ends") { !ended.isEmpty }
    }

    /// Submits what a model's field holds and waits for the lookup to end, giving up with an
    /// issue after a bound (R3-27).
    ///
    /// A submit awaited directly never returns when an engine waits for a signal the test has
    /// not sent yet, as when a rule that should have spared the ask broke. This one fails the
    /// test instead of stalling the gate.
    ///
    /// - Parameter model: The model.
    internal static func submit(_ model: SearchModel) async {
        await finished(Task { await model.submit() })
    }

    /// Waits until a condition holds, giving up with an issue after a bound (R3-27).
    ///
    /// - Parameter condition: The condition.
    internal static func until(_ condition: () -> Bool) async {
        await TestWait.until("what the screen was to show", condition)
    }
}
