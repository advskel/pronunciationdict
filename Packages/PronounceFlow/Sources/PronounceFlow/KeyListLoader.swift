import PronounceKit
import PronounceStore

/// Loads the key list into memory, once for the whole app, and holds it for every window
/// (REQ-SRCH-1, REQ-UI-3, D-241).
///
/// The load reads the keys in pages, off the main actor, so the dictionary's other reads run
/// between them, and the suggestions use REQ-READ-6 until it is done (D-235).
public actor KeyListLoader {
    /// The clock the load is timed on.
    private let clock: FlowClock

    /// The keys read at once (P-SRCH-10).
    private let pageSize: Int

    /// The load under way.
    private var loading: Task<Void, Never>?

    /// The list, once loaded.
    public private(set) var loaded: LoadedKeyList?

    /// Makes a loader that has loaded nothing.
    ///
    /// - Parameter clock: The clock the load is timed on.
    public init(clock: FlowClock = .continuous) {
        self.init(clock: clock, pageSize: FlowConstants.keyListPageSize)
    }

    /// Makes a loader that has loaded nothing, with a page size of its own, so that a test
    /// loads several pages from a few keys (R4-14).
    ///
    /// - Parameters:
    ///   - clock: The clock the load is timed on.
    ///   - pageSize: The keys read at once, at least one.
    internal init(clock: FlowClock, pageSize: Int) {
        self.clock = clock
        self.pageSize = max(1, pageSize)
    }

    /// Reads every key, page by page, into a list, off the main actor (REQ-READ-2).
    ///
    /// - Parameters:
    ///   - reader: Where the keys are read.
    ///   - clock: The clock the load is timed on.
    ///   - pageSize: The keys read at once (P-SRCH-10).
    /// - Returns: The list, or nil when a read failed or the keys are not in order.
    @concurrent
    private static func load(from reader: any EntryReading, clock: FlowClock, pageSize: Int)
        async -> LoadedKeyList?
    {
        let elapsed = clock.start()
        var last: String?
        do {
            var list = SearchKeyList(reserving: try await reader.keyListSize())
            while true {
                // P-SRCH-10: one page at a time, so other reads run between them.
                let page = try await reader.searchKeys(after: last, limit: pageSize)
                for row in page {
                    try list.append(key: row.key, popularity: row.popularity, display: row.display)
                }
                guard page.count == pageSize else {
                    break
                }
                last = page.last?.key
            }
            return LoadedKeyList(list: list, loadTime: elapsed())
        } catch {
            // A damaged dictionary shows itself on the lookups; the suggestions keep using
            // REQ-READ-6.
            return nil
        }
    }

    /// Starts the load, unless it is under way or done.
    ///
    /// A load that fails leaves nothing loaded, and a later call tries again.
    ///
    /// - Parameter reader: Where the keys are read.
    public func start(reading reader: any EntryReading) {
        guard loaded == nil, loading == nil else {
            return
        }
        loading = Task { [clock, pageSize] in
            let list = await Self.load(from: reader, clock: clock, pageSize: pageSize)
            loaded = list
            loading = nil
        }
    }

    /// Waits for the load under way, if any.
    ///
    /// - Returns: The list, or nil when none is loaded.
    public func finished() async -> LoadedKeyList? {
        await loading?.value
        return loaded
    }
}
