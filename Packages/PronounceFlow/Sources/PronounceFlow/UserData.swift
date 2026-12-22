import Foundation
import Observation
import PronounceFallback
import PronounceKit
import PronounceStore

/// The phone's own data as the screens show it: recent searches and favorites, one for the whole
/// app and shared by every window (`04` §5, REQ-UI-3).
///
/// When `user.sqlite` cannot be used, the lists stay empty and nothing is saved, without a word
/// to the user (REQ-UI-16, REQ-USR-7).
@MainActor
@Observable
public final class UserData {
    /// The way the store is opened: the store, or nil when it cannot be used this launch.
    public typealias Opener = @Sendable () async -> UserStore?

    /// The recent searches, newest first (REQ-USR-1).
    public private(set) var recentSearches: [RecentSearch] = []

    /// The favorites, newest first (REQ-UI-17).
    public private(set) var favorites: [FavoriteItem] = []

    /// The dictionary's sources, by whose ranks the favorites' cards are made as a result's are
    /// (REQ-UI-11); none until a dictionary is open.
    @ObservationIgnored private var sources: [DictionarySource] = []

    /// The store, once opened; nil before that and when it cannot be used.
    @ObservationIgnored private var store: UserStore?

    /// The opening under way or done, which later calls wait for.
    @ObservationIgnored private var opening: Task<Void, Never>?

    /// Opens the store.
    @ObservationIgnored private let opener: Opener

    /// The time of day of each search and favorite (REQ-USR-4).
    @ObservationIgnored private let clock: WallClock

    /// How many queries were submitted this launch (D-276).
    @ObservationIgnored private var submissions = 0

    /// How often Clear History ran this launch (D-276).
    @ObservationIgnored private var historyClears = 0

    /// How often the recent searches list was emptied this launch, by its Clear or by Clear
    /// History (D-286).
    @ObservationIgnored private var listClears = 0

    /// The searches kept this launch and still in the list, by search key, each with its
    /// submission, so that one whose answer came late goes below those submitted after it
    /// (REQ-USR-1, D-276).
    @ObservationIgnored private var kept: [String: (query: String, submission: Submission)] = [:]

    /// The change of the stored lists last started.
    ///
    /// Each waits for the one before it, so that no two are interleaved: a late query's place
    /// in the list, a deletion, a favorite that follows its card (D-276, D-280).
    @ObservationIgnored private var changing: Task<Void, Never>?

    /// Makes the data with a way to open its store.
    ///
    /// - Parameters:
    ///   - clock: The time of day.
    ///   - opener: Opens the store; by default none, so nothing is kept.
    public init(clock: WallClock = .system, opener: @escaping Opener = { nil }) {
        self.clock = clock
        self.opener = opener
    }

    /// Makes the data for a file, opened off the main actor.
    ///
    /// - Parameter url: The file, `user.sqlite` in Application Support (`04` §5).
    public convenience init(url: URL) {
        self.init { await Self.open(url: url) }
    }

    /// Opens the store off the main actor (REQ-ARCH-5).
    ///
    /// - Parameter url: The file.
    /// - Returns: The store, or nil.
    @concurrent
    nonisolated private static func open(url: URL) async -> UserStore? {
        UserStore.open(url: url)
    }

    /// The favorites' rows, each with its card made from its copy when the copy can be read
    /// (D-251), read off the main actor (REQ-ARCH-5).
    ///
    /// - Parameters:
    ///   - stored: The stored favorites.
    ///   - sources: The dictionary's sources.
    /// - Returns: The rows, in the same order.
    @concurrent
    nonisolated private static func items(
        for stored: [StoredFavorite], sources: [DictionarySource]
    ) async -> [FavoriteItem] {
        let builder = CardBuilder(sources: sources)
        return stored.map { favorite in
            let key = FavoriteKey(
                spelling: favorite.spelling, kind: favorite.kind, context: favorite.context)
            let entries = try? EntryCopy.entries(from: favorite.entries)
            return FavoriteItem(key: key, card: entries.flatMap(builder.card(ofCopy:)))
        }
    }

    /// The row a card is kept under: its first entry's (REQ-USR-2), or, when a favorite of
    /// another sound has that row, the next of its entries' that is free.
    ///
    /// The table has one row for a spelling, kind, and context, and the word *bass* is the first
    /// entry of the fish's card and of the music's, so the second star would replace the first.
    ///
    /// - Parameters:
    ///   - card: The card.
    ///   - others: The favorites that stay.
    /// - Returns: The row's key; nil for a card that shows no entry.
    private static func row(for card: EntryCard, besides others: [FavoriteItem]) -> FavoriteKey? {
        let taken = Set(others.map(\.key))
        return card.entries.map(FavoriteKey.init(entry:)).first { !taken.contains($0) }
            ?? FavoriteKey(card: card)
    }

    /// Opens the store once and reads its lists; a second call waits for the first.
    ///
    /// - Parameter sources: The dictionary's sources, when it is open; the first that are given
    ///   stay, since every window opens the same dictionary.
    public func start(sources: [DictionarySource] = []) async {
        if self.sources.isEmpty {
            self.sources = sources
        }
        if let opening {
            await opening.value
            return
        }
        let task = Task {
            store = await opener()
            await reloadRecentSearches()
            await reloadFavorites()
        }
        opening = task
        await task.value
    }

    /// Runs a change of the stored lists after every change started before it.
    ///
    /// - Parameter change: The change.
    private func inTurn(_ change: @escaping @MainActor () async -> Void) async {
        let previous = changing
        let task = Task {
            await previous?.value
            await change()
        }
        changing = task
        await task.value
    }

    /// Marks the moment a query is submitted (REQ-USR-1, D-276).
    ///
    /// - Returns: The submission, to keep the query under once it gives a result.
    internal func submission() -> Submission {
        submissions += 1
        return Submission(
            time: clock.now(),
            order: submissions,
            historyClears: historyClears,
            listClears: listClears
        )
    }

    /// Whether Clear History has not run since a query was submitted, so that the query and
    /// its answers may still be kept (REQ-PRIV-5, D-276).
    ///
    /// - Parameter submission: The query's submission.
    /// - Returns: False once Clear History ran after it.
    internal func keepsAnswers(of submission: Submission) -> Bool {
        submission.historyClears == historyClears
    }

    /// Keeps a submitted query that gave a result, as typed, under its search key, at the moment
    /// it was submitted (REQ-USR-1, D-253, D-276).
    ///
    /// A query submitted before Clear History ran is not kept. One whose result came after
    /// later searches were kept goes below them, in the order of submission, each with its own
    /// time.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - submission: When it was submitted.
    internal func remember(_ query: String, submitted submission: Submission) async {
        await start()
        await inTurn { [self] in
            await keep(query, submitted: submission)
        }
    }

    /// Writes a kept query to the store, at the moment it was submitted (REQ-USR-1, D-276).
    ///
    /// The store writes no time before its newest (REQ-USR-4), so the searches submitted after
    /// this one and kept while its answer was still coming are taken out and put back after
    /// it, each at its own moment.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - submission: When it was submitted.
    private func keep(_ query: String, submitted submission: Submission) async {
        let key = SpellingKeys.searchKey(query)
        // D-276, D-286: nothing submitted before Clear History or the list's Clear comes back
        // after it.
        guard let store, !key.isEmpty, keepsAnswers(of: submission),
            submission.listClears == listClears
        else {
            return
        }
        if let newer = kept[key], newer.submission.order > submission.order {
            // The same search, submitted again since, is already kept at its newer moment.
            return
        }
        kept[key] = (query, submission)
        let later = kept.filter { $0.key != key && $0.value.submission.order > submission.order }
            .sorted { $0.value.submission.order < $1.value.submission.order }
            .map { laterKey, search in
                NewRecentSearch(query: search.query, key: laterKey, date: search.submission.time)
            }
        // One transaction, so no later search is lost if the app stops in between.
        try? await store.addRecentSearches(
            [NewRecentSearch(query: query, key: key, date: submission.time)] + later)
        await reloadRecentSearches()
    }

    /// Steps 6 and 7 on the phone's own data (`07` §1, §5).
    ///
    /// - Parameter fallback: The engines.
    /// - Returns: The steps, with no saved answers when the store cannot be used (REQ-USR-7).
    internal func guesses(asking fallback: Fallback) async -> GuessLookup {
        await start()
        return GuessLookup(fallback: fallback, store: store, clock: clock)
    }

    /// Deletes one recent search (REQ-UI-7).
    ///
    /// - Parameter search: The search.
    public func delete(_ search: RecentSearch) async {
        // The row is gone: a late query that takes its place does not put it back (D-276).
        kept[search.key] = nil
        // R3-4: the store is opened first, so the deletion happens whenever it is asked for.
        await start()
        await inTurn { [self] in
            try? await store?.deleteRecentSearch(key: search.key)
            await reloadRecentSearches()
        }
    }

    /// Deletes every recent search, without asking (REQ-UI-7, D-253).
    public func clearRecentSearches() async {
        // The rows are gone: a late query that takes its place puts none back (D-276), and
        // one submitted before this is not kept (D-286).
        listClears += 1
        kept = [:]
        await start()
        await inTurn { [self] in
            try? await store?.clearRecentSearches()
            await reloadRecentSearches()
        }
    }

    /// Deletes every recent search and saved answer; favorites are kept (REQ-UI-18,
    /// REQ-PRIV-5).
    ///
    /// Nothing submitted before it comes back after it: a guess still under way keeps neither
    /// its query nor its answers (D-276).
    public func clearHistory() async {
        historyClears += 1
        listClears += 1
        kept = [:]
        // R3-4: the store is opened first, so the history is deleted whenever this is asked for.
        await start()
        await inTurn { [self] in
            try? await store?.clearHistory()
            await reloadRecentSearches()
        }
    }

    /// Whether a card is a favorite: one has its spelling and its sound (REQ-UI-14, REQ-USR-2,
    /// D-397).
    ///
    /// - Parameter card: The card.
    /// - Returns: True when Favorites has it.
    public func isFavorite(_ card: EntryCard) -> Bool {
        favorites.contains { $0.stars(card) }
    }

    /// Writes a card's favorite: its row, with a copy of its entries (REQ-USR-2, D-251).
    ///
    /// - Parameters:
    ///   - card: The card.
    ///   - key: The row's key.
    private func add(_ card: EntryCard, as key: FavoriteKey) async {
        try? await store?.addFavorite(
            spelling: key.spelling,
            kind: key.kind,
            context: key.context,
            entries: EntryCopy.text(of: card.entries),
            at: clock.now()
        )
    }

    /// Deletes favorites' rows.
    ///
    /// - Parameter keys: The rows' keys.
    private func delete(_ keys: [FavoriteKey]) async {
        for key in keys {
            try? await store?.removeFavorite(
                spelling: key.spelling, kind: key.kind, context: key.context)
        }
    }

    /// Adds a card to Favorites, with a copy of its entries, or removes it: then every favorite
    /// with its spelling and sound goes (REQ-UI-14, REQ-USR-2, D-251, D-397).
    ///
    /// - Parameter card: The card.
    public func toggleFavorite(_ card: EntryCard) async {
        await start()
        await inTurn { [self] in
            let starred = favorites.filter { $0.stars(card) }
            if !starred.isEmpty {
                await delete(starred.map(\.key))
            } else if let key = Self.row(for: card, besides: favorites) {
                await add(card, as: key)
            }
            await reloadFavorites()
        }
    }

    /// Has a favorite follow its card: when a guess's card is replaced by a later engine's
    /// answer while it is shown, a favorite of the earlier card becomes the new card, so the
    /// star stays on and one favorite remains (REQ-UI-14, D-280).
    ///
    /// The list changes before the store is written, in the same turn as the caller's change
    /// of cards, so the star does not blink. The new card is the newest favorite, as the store
    /// then has it (REQ-USR-4).
    ///
    /// - Parameters:
    ///   - earlier: The card that was shown.
    ///   - card: The card that replaces it.
    internal func moveFavorite(from earlier: EntryCard, to card: EntryCard) async {
        guard isFavorite(earlier) else {
            return
        }
        let replaced = favorites.filter { $0.stars(earlier) || $0.stars(card) }
        let others = favorites.filter { !replaced.contains($0) }
        guard let key = Self.row(for: card, besides: others) else {
            return
        }
        favorites = [FavoriteItem(key: key, card: card)] + others
        await inTurn { [self] in
            await delete(replaced.map(\.key))
            await add(card, as: key)
            await reloadFavorites()
        }
    }

    /// Removes a favorite (REQ-UI-17).
    ///
    /// - Parameter item: The favorite.
    public func remove(_ item: FavoriteItem) async {
        // R3-4: the store is opened first, so the favorite goes whenever this is asked for.
        await start()
        await inTurn { [self] in
            await delete([item.key])
            await reloadFavorites()
        }
    }

    /// Reads the recent searches again; a read that fails leaves the list empty (REQ-UI-16).
    ///
    /// The favorites are not read with them: a kept search changes none (R3-29).
    private func reloadRecentSearches() async {
        guard let store else {
            recentSearches = []
            return
        }
        recentSearches = (try? await store.recentSearches()) ?? []
    }

    /// Reads the favorites again, their copies decoded off the main actor (REQ-ARCH-5); a read
    /// that fails leaves the list empty (REQ-UI-16).
    private func reloadFavorites() async {
        guard let store else {
            favorites = []
            return
        }
        let stored = (try? await store.favorites()) ?? []
        favorites = await Self.items(for: stored, sources: sources)
    }

    /// Lets the data go when the app does.
    deinit {
        // Nothing to release: the store closes itself.
    }
}
