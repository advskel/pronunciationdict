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

    /// The load under way.
    private var loading: Task<Void, Never>?

    /// The list, once loaded.
    public private(set) var loaded: LoadedKeyList?

    /// Makes a loader that has loaded nothing.
    ///
    /// - Parameter clock: The clock the load is timed on.
    public init(clock: FlowClock = .continuous) {
        self.clock = clock
    }

    /// Reads every key, page by page, into a list, off the main actor (REQ-READ-2).
    ///
    /// - Parameters:
    ///   - reader: Where the keys are read.
    ///   - clock: The clock the load is timed on.
    /// - Returns: The list, or nil when a read failed or the keys are not in order.
    @concurrent
    private static func load(from reader: any EntryReading, clock: FlowClock) async
        -> LoadedKeyList?
    {
        let elapsed = clock.start()
        var list = SearchKeyList()
        var last: String?
        do {
            while true {
                // P-SRCH-10: one page at a time, so other reads run between them.
                let pageSize = FlowConstants.keyListPageSize
                let page = try await reader.searchKeys(after: last, limit: pageSize)
                for row in page {
                    try list.append(key: row.key, popularity: row.popularity, display: row.display)
                }
                guard page.count == pageSize else {
                    break
                }
                last = page.last?.key
            }
        } catch {
            // A damaged dictionary shows itself on the lookups; the suggestions keep using
            // REQ-READ-6.
            return nil
        }
        list.finish()
        return LoadedKeyList(list: list, loadTime: elapsed())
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
        loading = Task { [clock] in
            let list = await Self.load(from: reader, clock: clock)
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
