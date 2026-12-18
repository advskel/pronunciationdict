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

    /// The phone's own data, shared by every window (REQ-UI-3, `04` §5).
    public let userData: UserData

    /// Whether the empty field shows the hint: only when there is no recent search (REQ-UI-7,
    /// D-130).
    public var showsHint: Bool {
        content == .hint && userData.recentSearches.isEmpty
    }

    /// Whether the empty field shows the recent searches (REQ-UI-7).
    public var showsRecentSearches: Bool {
        content == .hint && !userData.recentSearches.isEmpty
    }

    /// Every source of the dictionary, in rank order, for Data sources (REQ-READ-4, REQ-UI-19).
    public var sources: [DictionarySource] { dictionary?.sources ?? [] }

    /// The dictionary's data version, for About (REQ-UI-20); nil until it is open.
    public var dataVersion: String? { dictionary?.dataVersion }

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

        case .hint, .cards, .corrected, .nothingFound, .suggestions:
            true
        }
    }

    /// Makes the model with a way to open the dictionary.
    ///
    /// - Parameters:
    ///   - keyList: The key list, shared by every window (REQ-UI-3).
    ///   - userData: The phone's own data, shared by every window; by default none is kept.
    ///   - clock: The clock of the pause and the timings.
    ///   - opener: Opens the dictionary, or gives the problem that stops its use, or nil when
    ///     the opening was cancelled.
    public init(
        keyList: KeyListLoader = KeyListLoader(),
        userData: UserData = UserData(),
        clock: FlowClock = .continuous,
        opener: @escaping Opener
    ) {
        self.keyList = keyList
        self.userData = userData
        self.clock = clock
        self.opener = opener
    }

    /// Makes the model for a dictionary file.
    ///
    /// - Parameters:
    ///   - dictionaryURL: The file, or nil when the app bundle has none.
    ///   - keyList: The key list, shared by every window (REQ-UI-3).
    ///   - userData: The phone's own data, shared by every window.
    public convenience init(
        dictionaryURL: URL?,
        keyList: KeyListLoader = KeyListLoader(),
        userData: UserData = UserData()
    ) {
        self.init(keyList: keyList, userData: userData) {
            await OpenedDictionary.open(url: dictionaryURL)
        }
    }

    /// Runs steps 1 to 5 of the lookup and builds what the area shows, off the main actor
    /// (`07` §1, REQ-ARCH-5).
    ///
    /// - Parameters:
    ///   - text: What the user submitted.
    ///   - opened: The dictionary.
    ///   - keyList: The key list, which the typo steps wait for (D-249).
    ///   - correcting: False after "Search instead" (REQ-FLOW-6).
    ///   - turnedDown: The correction turned down, if any.
    /// - Returns: The content, or the error of a failed read.
    @concurrent
    nonisolated private static func look(
        up text: String,
        in opened: OpenedDictionary,
        keyList: KeyListLoader,
        correcting: Bool,
        turnedDown: String?
    ) async -> Result<SearchContent, DictionaryReadError> {
        do throws(DictionaryReadError) {
            let outcome = try await Lookup(reader: opened.reader, keyList: keyList).outcome(
                for: text, correcting: correcting, turnedDown: turnedDown)
            let cards = CardBuilder(sources: opened.sources).cards(for: outcome.entries)
            if let correction = outcome.correction {
                return .success(.corrected(correction, cards))
            }
            if cards.isEmpty {
                return .success(.nothingFound(didYouMean: outcome.didYouMean))
            }
            return .success(.cards(cards, didYouMean: outcome.didYouMean))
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
            // REQ-UI-7: the empty field's recent searches are read before it shows.
            await userData.start()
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

    /// Submits a "Did you mean" word, as a suggestion is submitted (REQ-UI-15, D-249).
    ///
    /// - Parameter word: The word's text.
    public func submit(didYouMean word: String) async {
        await submit(suggestion: word)
    }

    /// Submits a recent search: its text goes in the field and is looked up (REQ-UI-7,
    /// REQ-FLOW-1).
    ///
    /// - Parameter search: The recent search.
    public func submit(recent search: RecentSearch) async {
        await submit(suggestion: search.query)
    }

    /// Runs a fresh lookup of a favorite's spelling, as a tapped recent search does (REQ-UI-17,
    /// REQ-USR-2).
    ///
    /// - Parameter favorite: The favorite.
    public func submit(favorite: FavoriteItem) async {
        await submit(suggestion: favorite.key.spelling)
    }

    /// After a correction, looks up the query as typed without correcting it: step 4 only
    /// offers "Did you mean", leaving out the correction turned down (REQ-FLOW-6, D-249).
    public func searchInstead() async {
        guard case .corrected(let correction, _) = content else {
            return
        }
        await lookUp(correction.typed, correcting: false, turnedDown: correction.shown)
    }

    /// Runs the lookup for a text, and shows its result (REQ-FLOW-1, REQ-UI-8).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - correcting: False after "Search instead".
    ///   - turnedDown: The correction turned down, if any.
    private func lookUp(_ text: String, correcting: Bool = true, turnedDown: String? = nil)
        async
    {
        guard isSearchEnabled, let opened = dictionary, !SpellingKeys.searchKey(text).isEmpty
        else {
            return
        }
        stopSuggesting()
        let lookup = latest
        let outcome = await Self.look(
            up: text,
            in: opened,
            keyList: keyList,
            correcting: correcting,
            turnedDown: turnedDown
        )
        guard lookup == latest else {
            return
        }
        switch outcome {
        case .success(let result):
            content = result
            if result.givesResult {
                // REQ-USR-1, D-253: a query that gave a result is kept, as submitted.
                await userData.remember(text)
            }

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
