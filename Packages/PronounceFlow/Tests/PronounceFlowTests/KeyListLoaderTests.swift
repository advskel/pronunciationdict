import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the key list's load (REQ-SRCH-1, REQ-UI-3).
@Suite(.timeLimit(.minutes(1)))
internal struct KeyListLoaderTests {
    /// A reader of three keys that counts the loads of its key list.
    ///
    /// - Parameter gate: A signal each read of the first page waits for, if any.
    /// - Returns: The reader.
    private static func probe(gate: AsyncStream<Void>?) -> KeyListProbeReader {
        let rows = ["a", "b", "c"].map { SearchKeyRow(key: $0, popularity: 1, display: $0) }
        return KeyListProbeReader(
            StubReader([:], error: nil, keys: rows), failsKeyList: false, gate: gate)
    }

    @Test
    internal func `P-SRCH-10 the key list is read in pages of 4,096 keys`() async {
        let reader = Self.probe(gate: nil)
        let loader = KeyListLoader(clock: FlowClock(ManualClock()))
        await loader.start(reading: reader)
        _ = await loader.finished()
        // R3-24: the page size is the parameter, kept in the package's constants.
        #expect(reader.pageLimits == [FlowConstants.keyListPageSize])
        #expect(FlowConstants.keyListPageSize == 4_096)
    }

    @Test
    internal func `REQ-READ-2 a list of several pages loads each key once, in order`() async {
        // R4-14: ten keys in pages of three take four reads, the last of one key; nine take a
        // fourth, empty read. A key read twice or out of order fails the load.
        for count in [10, 9] {
            let rows = (0..<count).map { index in
                SearchKeyRow(key: "k\(index)", popularity: index + 1, display: "K\(index)")
            }
            let reader = KeyListProbeReader(
                StubReader([:], error: nil, keys: rows), failsKeyList: false, gate: nil)
            let loader = KeyListLoader(clock: FlowClock(ManualClock()), pageSize: 3)
            await loader.start(reading: reader)
            let loaded = await loader.finished()
            #expect(reader.pageLimits == [3, 3, 3, 3])
            let matcher = loaded?.matcher
            let texts = matcher?.prefixMatches(of: "k", count: 2 * count).map(\.text) ?? []
            #expect(Set(texts) == Set(rows.map(\.display)))
            #expect(texts.count == count)
            for row in rows {
                #expect(matcher?.popularity(ofKey: row.key) == row.popularity, "\(row.key)")
            }
        }
    }

    @Test
    internal func `REQ-UI-3 a list that has loaded is not loaded again`() async {
        // R3-27: every window starts the same loader; only the first start reads.
        let reader = Self.probe(gate: nil)
        let loader = KeyListLoader(clock: FlowClock(ManualClock()))
        await loader.start(reading: reader)
        #expect(await loader.finished()?.matcher.contains(key: "b") == true)
        await loader.start(reading: reader)
        _ = await loader.finished()
        #expect(reader.loads == 1)
    }

    @Test
    internal func `REQ-UI-3 a start while the list is loading starts no second load`() async {
        let (gate, open) = AsyncStream<Void>.makeStream()
        let reader = Self.probe(gate: gate)
        let loader = KeyListLoader(clock: FlowClock(ManualClock()))
        await loader.start(reading: reader)
        await TestWait.until("the load reads its first page") { reader.loads > 0 }
        #expect(reader.loads == 1)
        // The first page is held: the load is under way.
        await loader.start(reading: reader)
        // One signal for the load, and one for a second load that must not have started.
        open.yield()
        open.yield()
        #expect(await loader.finished()?.matcher.contains(key: "c") == true)
        #expect(reader.loads == 1)
    }

    @Test
    internal func `REQ-SRCH-1 the key list loads every key of the dictionary, once`() async throws {
        let opened = try await FixtureDictionary.opened()
        let loader = KeyListLoader(clock: FlowClock(ManualClock()))
        #expect(await loader.loaded == nil)
        await loader.start(reading: opened.reader)
        await loader.start(reading: opened.reader)
        let list = try #require(await loader.finished())
        let rows = try await opened.reader.searchKeys(after: nil, limit: Int.max)
        #expect(rows.count > 60)
        #expect(list.matcher.prefixMatches(of: "", count: 8).isEmpty)
        #expect(list.matcher.prefixMatches(of: "peabody", count: rows.count).count == 2)
        #expect(list.byteCount > 0)
    }

    @Test
    internal func `REQ-SRCH-1 a load that fails leaves nothing, and a later start tries again`()
        async
    {
        let loader = KeyListLoader(clock: FlowClock(ManualClock()))
        await loader.start(reading: StubReader([:], error: .damaged("read")))
        #expect(await loader.finished() == nil)
        let row = SearchKeyRow(key: "the", popularity: 255, display: "the")
        await loader.start(reading: StubReader([:], error: nil, keys: [row]))
        #expect(
            await loader.finished()?.matcher.prefixMatches(of: "th", count: 8).map(\.text) == [
                "the"
            ])
    }
}
