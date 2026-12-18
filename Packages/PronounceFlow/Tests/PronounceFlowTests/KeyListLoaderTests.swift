import PronounceStore
import Testing

@testable import PronounceFlow

/// Tests of the key list's load (REQ-SRCH-1, REQ-UI-3).
internal struct KeyListLoaderTests {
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
