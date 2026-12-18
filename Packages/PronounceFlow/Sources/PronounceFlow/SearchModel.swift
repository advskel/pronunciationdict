import Foundation
import Observation
import PronounceKit
import PronounceStore

/// The state behind the search screen, and the lookup it runs on a submit (`06` §2 to §4,
/// `07` §1, D-124).
@preconcurrency  // SwiftLint asks it of a public main-actor type; every caller is Swift 6 (R1-31).
@MainActor
@Observable
public final class SearchModel {
    /// The way the dictionary is opened: the dictionary, the problem that stops its use, or nil
    /// when the opening was cancelled (R1-10).
    public typealias Opener = @Sendable () async -> Result<OpenedDictionary, DictionaryProblem>?

    /// What the content area shows.
    public private(set) var content: SearchContent = .opening

    /// The figures of the last suggestion search, for the Debug line (REQ-UI-24, D-240).
    public private(set) var suggestionTimes: SuggestionTimes?

    /// What the field holds, kept as typed.
    private var typed = ""

    /// The dictionary, once opened.
    private var dictionary: OpenedDictionary?

    /// The number of the latest lookup, so that an earlier one that ends later is ignored.
    private var latest = 0

    /// The opening under way, which a second `start()` waits for instead of opening again
    /// (R1-24).
    @ObservationIgnored private var opening: Task<Void, Never>?

    /// Opens the dictionary.
    @ObservationIgnored private let opener: Opener

    /// The key list, shared by every window (REQ-SRCH-1, REQ-UI-3).
    @ObservationIgnored private let keyList: KeyListLoader

    /// The clock of the pause and of the timings (P-SRCH-1, REQ-DEV-5).
    @ObservationIgnored private let clock: FlowClock

    /// The suggestion search waiting or under way, which a new keystroke cancels (REQ-SRCH-5).
    @ObservationIgnored internal private(set) var suggesting: Task<Void, Never>?

    /// What the field holds: at most P-FB-1 characters (REQ-FLOW-2).
    ///
    /// Editing keeps what the area shows until the suggestions for the new text arrive, after
    /// the pause of P-SRCH-1 (REQ-UI-6, D-128, D-241); an empty field shows the hint. Typing
    /// never starts a lookup (REQ-FLOW-1).
    public var query: String {
        get { typed }
        set {
            let kept = String(newValue.prefix(FlowConstants.longestQuery))
            if kept == typed, kept != newValue {
                // R1-23: the field holds more than was kept, and an equal value tells observers
                // nothing, so tell them anyway: the field then shows only what was kept.
                withMutation(keyPath: \.typed) {
                    // Nothing changes: the call only tells observers.
                }
            }
            guard kept != typed else {
                return
            }
            typed = kept
            guard isSearchEnabled else {
                return
            }
            stopSuggesting()
            if typed.isEmpty {
                content = .hint
            } else {
                suggest(for: typed)
            }
        }
    }

    /// Whether the field takes input: not while the dictionary opens, nor when it cannot be used
    /// (`06` §4).
    public var isSearchEnabled: Bool {
        switch content {
        case .opening, .problem:
            false

        case .hint, .cards, .nothingFound, .suggestions:
            true
        }
    }

    /// Makes the model with a way to open the dictionary.
    ///
    /// - Parameters:
    ///   - keyList: The key list, shared by every window (REQ-UI-3).
    ///   - clock: The clock of the pause and the timings.
    ///   - opener: Opens the dictionary, or gives the problem that stops its use, or nil when
    ///     the opening was cancelled.
    public init(
        keyList: KeyListLoader = KeyListLoader(),
        clock: FlowClock = .continuous,
        opener: @escaping Opener
    ) {
        self.keyList = keyList
        self.clock = clock
        self.opener = opener
    }

    /// Makes the model for a dictionary file.
    ///
    /// - Parameters:
    ///   - dictionaryURL: The file, or nil when the app bundle has none.
    ///   - keyList: The key list, shared by every window (REQ-UI-3).
    public convenience init(dictionaryURL: URL?, keyList: KeyListLoader = KeyListLoader()) {
        self.init(keyList: keyList) { await OpenedDictionary.open(url: dictionaryURL) }
    }

    /// Runs step 1 of the lookup and builds the cards, off the main actor (REQ-ARCH-5).
    ///
    /// - Parameters:
    ///   - text: What the user typed.
    ///   - opened: The dictionary.
    /// - Returns: The cards, or the error of a failed read.
    @concurrent
    nonisolated private static func look(up text: String, in opened: OpenedDictionary)
        async -> Result<[EntryCard], DictionaryReadError>
    {
        do throws(DictionaryReadError) {
            let entries = try await ExactLookup(reader: opened.reader).entries(for: text)
            return .success(CardBuilder(sources: opened.sources).cards(for: entries))
        } catch {
            return .failure(error)
        }
    }

    /// Finds the suggestions for a text and the time they took, off the main actor
    /// (REQ-SRCH-5).
    ///
    /// - Parameters:
    ///   - text: What the user typed.
    ///   - opened: The dictionary.
    ///   - keyList: The key list's loader.
    ///   - clock: The clock the search is timed on.
    /// - Returns: The suggestions, or the error of a failed read, with the figures.
    @concurrent
    nonisolated private static func suggestions(
        for text: String, in opened: OpenedDictionary, keyList: KeyListLoader, clock: FlowClock
    ) async -> (Result<[String], DictionaryReadError>, SuggestionTimes) {
        let elapsed = clock.start()
        let loaded = await keyList.loaded
        let search = SuggestionSearch(reader: opened.reader, keyList: loaded)
        let outcome: Result<[String], DictionaryReadError>
        do throws(DictionaryReadError) {
            outcome = .success(try await search.suggestions(for: text))
        } catch {
            outcome = .failure(error)
        }
        // P-DEV-3: timed from the end of the pause until the suggestions are ready (D-240).
        let times = SuggestionTimes(
            search: elapsed(), listLoad: loaded?.loadTime, listBytes: loaded?.byteCount)
        return (outcome, times)
    }

    /// Opens the dictionary, once, and shows the hint or the dictionary problem (REQ-DB-3).
    ///
    /// A second call while the first is opening waits for it (R1-24). An opening that was
    /// cancelled leaves the screen opening, and a later call tries again (R1-10).
    public func start() async {
        guard case .opening = content, dictionary == nil else {
            return
        }
        if let opening {
            await opening.value
            return
        }
        let task = Task { await open() }
        opening = task
        await task.value
    }

    /// Opens the dictionary and shows what came of it.
    private func open() async {
        defer { opening = nil }
        switch await opener() {
        case .success(let opened):
            dictionary = opened
            content = .hint
            // REQ-SRCH-1: the key list loads once for the whole app, off the main actor.
            await keyList.start(reading: opened.reader)

        case .failure(let problem):
            content = .problem(problem)

        case nil:
            // R1-10: a cancelled opening says nothing about the file; stay opening.
            break
        }
    }

    /// Runs the lookup for what the field holds (REQ-FLOW-1, REQ-UI-8).
    ///
    /// A query whose search key is empty does nothing (REQ-FLOW-2). A read that fails shows the
    /// dictionary problem, the only error a user sees (REQ-UI-16); a cancelled one changes
    /// nothing (R1-10).
    public func submit() async {
        await lookUp(typed)
    }

    /// Submits a suggestion: its text goes in the field, cut to P-FB-1, and the lookup runs on
    /// the whole text (REQ-UI-6, D-241).
    ///
    /// - Parameter suggestion: The suggestion's text.
    public func submit(suggestion: String) async {
        let kept = String(suggestion.prefix(FlowConstants.longestQuery))
        if kept != typed {
            typed = kept
        }
        await lookUp(suggestion)
    }

    /// Runs the lookup for a text, and shows its cards (REQ-FLOW-1, REQ-UI-8).
    ///
    /// - Parameter text: The text.
    private func lookUp(_ text: String) async {
        guard isSearchEnabled, let opened = dictionary, !SpellingKeys.searchKey(text).isEmpty
        else {
            return
        }
        stopSuggesting()
        let lookup = latest
        let outcome = await Self.look(up: text, in: opened)
        guard lookup == latest else {
            return
        }
        switch outcome {
        case .success(let cards):
            content = cards.isEmpty ? .nothingFound : .cards(cards)

        case .failure(let error):
            if let problem = DictionaryProblem(error) {
                content = .problem(problem)
            }
        }
    }

    /// Cancels the suggestion search waiting or under way, and makes any result still to come
    /// stale (REQ-SRCH-5).
    private func stopSuggesting() {
        suggesting?.cancel()
        suggesting = nil
        latest += 1
    }

    /// Starts the suggestion search for a text after the pause of P-SRCH-1 (REQ-UI-6).
    ///
    /// The area keeps what it shows until the suggestions arrive; a search that a newer
    /// keystroke or a lookup overtook shows nothing, and a read that fails shows the dictionary
    /// problem (REQ-UI-16), unless it was cancelled.
    ///
    /// - Parameter text: The text typed so far.
    private func suggest(for text: String) {
        guard let opened = dictionary, !SpellingKeys.searchKey(text).isEmpty else {
            return
        }
        let search = latest
        suggesting = Task { [keyList, clock] in
            do {
                try await clock.sleep(for: FlowConstants.suggestionPause)
            } catch {
                return
            }
            let (outcome, times) = await Self.suggestions(
                for: text, in: opened, keyList: keyList, clock: clock)
            guard search == latest, !Task.isCancelled else {
                return
            }
            suggestionTimes = times
            switch outcome {
            case .success(let texts):
                content = .suggestions(texts)

            case .failure(let error):
                if let problem = DictionaryProblem(error) {
                    content = .problem(problem)
                }
            }
        }
    }

    /// Lets the model go when its window's screen does (R1-24, R1-31).
    deinit {
        // Nothing to release: the dictionary closes itself.
    }
}
