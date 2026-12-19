import Foundation
import Observation
import PronounceFallback
import PronounceKit
import PronounceStore

/// The state behind the search screen, and the lookup it runs on a submit (`06` §2 to §4,
/// `07` §1, D-124).
@MainActor
@Observable
public final class SearchModel {
    /// The way the dictionary is opened: the dictionary, the problem that stops its use, or nil
    /// when the opening was cancelled (R1-10).
    public typealias Opener = @Sendable () async -> Result<OpenedDictionary, DictionaryProblem>?

    /// What the content area shows.
    public internal(set) var content: SearchContent = .opening

    /// How many submits have had their answer shown, counted once for each submit: VoiceOver
    /// moves to the answer when it grows, and not when a guess changes a card in place
    /// (REQ-A11Y-1, REQ-FB-6, D-331).
    public internal(set) var answersShown = 0

    /// Whether the quiet progress mark shows: an engine is still answering for the result on
    /// screen, in step 7 or in REQ-SAVE-2's background ask (`06` §4, D-269).
    public internal(set) var isGuessing = false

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

    /// The number of the lookup whose answer was last counted in `answersShown`.
    @ObservationIgnored internal var answeredLookup: Int?

    /// What the field holds, kept as typed.
    private var typed = ""

    /// The dictionary, once opened.
    internal private(set) var dictionary: OpenedDictionary?

    /// The number of the latest lookup, so that an earlier one that ends later is ignored.
    internal private(set) var latest = 0

    /// The opening under way, which a second `start()` waits for instead of opening again
    /// (R1-24).
    @ObservationIgnored private var opening: Task<Void, Never>?

    /// Opens the dictionary.
    @ObservationIgnored private let opener: Opener

    /// The key list, shared by every window (REQ-SRCH-1, REQ-UI-3).
    @ObservationIgnored internal let keyList: KeyListLoader

    /// The clock of the pause and of the timings (P-SRCH-1, REQ-DEV-5).
    @ObservationIgnored private let clock: FlowClock

    /// The engines of step 7 (`07` §4).
    @ObservationIgnored private let fallback: Fallback

    /// Step 7 under way, by the query's search key: it goes on when the user moves on, and
    /// saves the answers (D-270); a second submit of the query joins it (D-284).
    @ObservationIgnored internal var guesses: [String: RunningGuess] = [:]

    /// REQ-SAVE-2's background asks under way, by the query's search key; a second submit of
    /// the query joins its ask (D-284).
    @ObservationIgnored internal var refreshes: [String: RunningRefresh] = [:]

    /// The background ask of REQ-SAVE-2 for the saved answer last shown, if any.
    @ObservationIgnored internal var refreshing: Task<Void, Never>?

    /// The warm-up last started, if any (REQ-FB-11).
    @ObservationIgnored internal private(set) var warming: Task<Void, Never>?

    /// The deletion of saved answers the dictionary has, once the key list has loaded
    /// (REQ-SAVE-3).
    @ObservationIgnored internal private(set) var sweeping: Task<Void, Never>?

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
            // P-FB-1, read where the rule is (REQ-ARCH-6, D-276).
            let kept = String(newValue.prefix(Fallback.longestQuery))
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
            let wasEmpty = typed.isEmpty
            typed = kept
            guard isSearchEnabled else {
                return
            }
            stopSuggesting()
            if typed.isEmpty {
                content = .hint
            } else {
                if wasEmpty {
                    warmUp()
                }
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

        case .hint, .cards, .corrected, .guessing, .nothingFound, .suggestions:
            true
        }
    }

    /// Makes the model with a way to open the dictionary.
    ///
    /// - Parameters:
    ///   - keyList: The key list, shared by every window (REQ-UI-3).
    ///   - userData: The phone's own data, shared by every window; by default none is kept.
    ///   - clock: The clock of the pause and the timings.
    ///   - fallback: The engines of step 7; by default none, so nothing is guessed.
    ///   - opener: Opens the dictionary, or gives the problem that stops its use, or nil when
    ///     the opening was cancelled.
    public init(
        keyList: KeyListLoader = KeyListLoader(),
        userData: UserData = UserData(),
        clock: FlowClock = .continuous,
        fallback: Fallback = Fallback(engines: []),
        opener: @escaping Opener
    ) {
        self.keyList = keyList
        self.userData = userData
        self.clock = clock
        self.fallback = fallback
        self.opener = opener
    }

    /// Makes the model for a dictionary file.
    ///
    /// - Parameters:
    ///   - dictionaryURL: The file, or nil when the app bundle has none.
    ///   - keyList: The key list, shared by every window (REQ-UI-3).
    ///   - userData: The phone's own data, shared by every window.
    ///   - fallback: The engines of step 7, shared by every window; by default none.
    public convenience init(
        dictionaryURL: URL?,
        keyList: KeyListLoader = KeyListLoader(),
        userData: UserData = UserData(),
        fallback: Fallback = Fallback(engines: [])
    ) {
        self.init(keyList: keyList, userData: userData, fallback: fallback) {
            await OpenedDictionary.open(url: dictionaryURL)
        }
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
            // REQ-SAVE-3: once the key list has loaded, saved answers the dictionary has go.
            sweeping = Task { [keyList, fallback, userData] in
                guard let loaded = await keyList.finished() else {
                    return
                }
                await userData.guesses(asking: fallback).sweep(keyList: loaded)
            }

        case .failure(let problem):
            content = .problem(problem)
            // R3-4: the phone's own data needs no dictionary: Favorites lists its rows and
            // Clear History deletes what it says, whatever state the dictionary is in.
            await userData.start()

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
        await lookUp(typed, turnedDown: [])
    }

    /// Submits a suggestion: its text goes in the field, cut to P-FB-1, and the lookup runs on
    /// the whole text (REQ-UI-6, D-241).
    ///
    /// - Parameter suggestion: The suggestion's text.
    public func submit(suggestion: String) async {
        // R3-4: a field that takes no input is not filled either (`06` §4).
        guard isSearchEnabled else {
            return
        }
        let kept = String(suggestion.prefix(Fallback.longestQuery))
        let wasEmpty = typed.isEmpty
        if kept != typed {
            typed = kept
        }
        if wasEmpty, !typed.isEmpty {
            // REQ-FB-11: the field went from empty to holding text, as when typing starts
            // (R3-30).
            warmUp()
        }
        await lookUp(suggestion, turnedDown: [])
    }

    /// Runs the lookup for a text, and shows its result (REQ-FLOW-1, REQ-UI-8).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - turnedDown: After "Search instead", which looks the text up without correcting it
    ///     (REQ-FLOW-6), the texts step 4 leaves out (D-285); none otherwise.
    internal func lookUp(_ text: String, turnedDown: Set<String>) async {
        guard isSearchEnabled, let opened = dictionary, !SpellingKeys.searchKey(text).isEmpty
        else {
            return
        }
        stopSuggesting()
        let lookup = latest
        // REQ-USR-1, D-276: a query is kept at the moment it was submitted, also when its
        // result comes later, from step 7.
        let submission = userData.submission()
        let steps = await userData.guesses(asking: fallback)
        let outcome = await Self.look(
            up: text,
            in: opened,
            keyList: keyList,
            guesses: steps,
            turnedDown: turnedDown
        )
        guard lookup == latest else {
            return
        }
        switch outcome {
        case .success(let result):
            content = result.content
            noteAnswer()
            if case .guessing(let didYouMean) = result.content {
                // The screen shows each answer as it comes; the submit ends with the last.
                await guess(
                    text,
                    didYouMean: didYouMean,
                    steps: steps,
                    sources: opened.sources,
                    submission: submission
                )
                return
            }
            if let saved = result.saved {
                refresh(
                    text,
                    saved: saved,
                    steps: steps,
                    sources: opened.sources,
                    submission: submission
                )
            }
            if result.content.givesResult {
                // REQ-USR-1, D-253: a query that gave a result is kept, as submitted.
                await userData.remember(text, submitted: submission)
            }

        case .failure(let error):
            if let problem = DictionaryProblem(error) {
                content = .problem(problem)
            }
        }
    }

    /// Has the engines get ready as the user starts typing (REQ-FB-11, D-273).
    ///
    /// A guess that may follow then comes sooner. Typing still starts no lookup (REQ-FLOW-1).
    /// The engines get ready off the main actor (REQ-ARCH-5).
    private func warmUp() {
        warming = Task { [fallback] in
            await fallback.prewarm()
        }
    }

    /// Cancels the suggestion search waiting or under way, and makes any result still to come
    /// stale (REQ-SRCH-5).
    private func stopSuggesting() {
        suggesting?.cancel()
        suggesting = nil
        latest += 1
        isGuessing = false
    }

    /// Starts the suggestion search for a text after the pause of P-SRCH-1 (REQ-UI-6).
    ///
    /// The area keeps what it shows until the suggestions arrive; a search that a newer
    /// keystroke or a lookup overtook shows nothing, and a read that fails shows the dictionary
    /// problem (REQ-UI-16), unless it was cancelled. A text with no letter or digit matches
    /// nothing, so after the pause the area shows nothing (`06` §4, R3-28).
    ///
    /// - Parameter text: The text typed so far.
    private func suggest(for text: String) {
        guard let opened = dictionary else {
            return
        }
        let search = latest
        let hasKey = !SpellingKeys.searchKey(text).isEmpty
        suggesting = Task { [keyList, clock] in
            do {
                try await clock.sleep(for: FlowConstants.suggestionPause)
            } catch {
                return
            }
            guard hasKey else {
                // R3-28: no progress mark, old suggestion, or result stays under such a text.
                if search == latest, !Task.isCancelled {
                    content = .suggestions([])
                }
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
