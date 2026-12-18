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
@preconcurrency  // SwiftLint asks it of a public main-actor type; every caller is Swift 6 (R1-31).
@MainActor
@Observable
public final class UserData {
    /// The way the store is opened: the store, or nil when it cannot be used this launch.
    public typealias Opener = @Sendable () async -> UserStore?

    /// The recent searches, newest first (REQ-USR-1).
    public private(set) var recentSearches: [RecentSearch] = []

    /// The favorites, newest first (REQ-UI-17).
    public private(set) var favorites: [FavoriteItem] = []

    /// The store, once opened; nil before that and when it cannot be used.
    @ObservationIgnored private var store: UserStore?

    /// The opening under way or done, which later calls wait for.
    @ObservationIgnored private var opening: Task<Void, Never>?

    /// Opens the store.
    @ObservationIgnored private let opener: Opener

    /// The time of day of each search and favorite (REQ-USR-4).
    @ObservationIgnored private let clock: WallClock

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

    /// A favorite's row: its card, made from its copy, when the copy can be read (D-251).
    ///
    /// - Parameter stored: The stored favorite.
    /// - Returns: The row.
    private static func item(for stored: StoredFavorite) -> FavoriteItem {
        let key = FavoriteKey(spelling: stored.spelling, kind: stored.kind, context: stored.context)
        let entries = try? EntryCopy.entries(from: stored.entries)
        // The row shows no source line, so the builder needs no source names (D-251).
        let card = entries.flatMap { CardBuilder(sources: []).cards(for: $0).first }
        return FavoriteItem(key: key, card: card)
    }

    /// Opens the store once and reads its lists; a second call waits for the first.
    public func start() async {
        if let opening {
            await opening.value
            return
        }
        let task = Task {
            store = await opener()
            await reload()
        }
        opening = task
        await task.value
    }

    /// Keeps a submitted query that gave a result, as typed, under its search key (REQ-USR-1,
    /// D-253).
    ///
    /// - Parameter query: The query.
    public func remember(_ query: String) async {
        await start()
        let key = SpellingKeys.searchKey(query)
        guard let store, !key.isEmpty else {
            return
        }
        try? await store.addRecentSearch(query, key: key, at: clock.now())
        await reload()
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
        try? await store?.deleteRecentSearch(key: search.key)
        await reload()
    }

    /// Deletes every recent search, without asking (REQ-UI-7, D-253).
    public func clearRecentSearches() async {
        try? await store?.clearRecentSearches()
        await reload()
    }

    /// Deletes every recent search and saved answer; favorites are kept (REQ-UI-18,
    /// REQ-PRIV-5).
    public func clearHistory() async {
        try? await store?.clearHistory()
        await reload()
    }

    /// Whether a card is a favorite (REQ-UI-14).
    ///
    /// - Parameter card: The card.
    /// - Returns: True when Favorites has it.
    public func isFavorite(_ card: EntryCard) -> Bool {
        guard let key = FavoriteKey(card: card) else {
            return false
        }
        return favorites.contains { $0.key == key }
    }

    /// Adds a card to Favorites, with a copy of its entries, or removes it (REQ-UI-14,
    /// REQ-USR-2, D-251).
    ///
    /// - Parameter card: The card.
    public func toggleFavorite(_ card: EntryCard) async {
        await start()
        guard let store, let key = FavoriteKey(card: card) else {
            return
        }
        if isFavorite(card) {
            try? await store.removeFavorite(
                spelling: key.spelling, kind: key.kind, context: key.context)
        } else {
            try? await store.addFavorite(
                spelling: key.spelling,
                kind: key.kind,
                context: key.context,
                entries: EntryCopy.text(of: card.entries),
                at: clock.now()
            )
        }
        await reload()
    }

    /// Removes a favorite (REQ-UI-17).
    ///
    /// - Parameter item: The favorite.
    public func remove(_ item: FavoriteItem) async {
        try? await store?.removeFavorite(
            spelling: item.key.spelling, kind: item.key.kind, context: item.key.context)
        await reload()
    }

    /// Reads both lists again; a read that fails leaves the lists empty (REQ-UI-16).
    private func reload() async {
        guard let store else {
            recentSearches = []
            favorites = []
            return
        }
        recentSearches = (try? await store.recentSearches()) ?? []
        let stored = (try? await store.favorites()) ?? []
        favorites = stored.map(Self.item(for:))
    }

    /// Lets the data go when the app does.
    deinit {
        // Nothing to release: the store closes itself.
    }
}
