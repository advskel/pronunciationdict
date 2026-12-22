import Testing

@testable import PronounceKit

/// Tests of the ranking of keys that start with a query, from the list in memory and from the
/// dictionary (REQ-SRCH-2, D-404).
internal struct PrefixKeyTests {
    @Test
    internal func `REQ-SRCH-2 the more popular ranks first, then the shorter, then code points`() {
        let keys = [
            PrefixKey(key: "jordan", popularity: 9, text: "Jordan"),
            PrefixKey(key: "jobb", popularity: 7, text: "Jobb"),
            PrefixKey(key: "joba", popularity: 7, text: "Joba"),
            PrefixKey(key: "job", popularity: 7, text: "job"),
            PrefixKey(key: "johns", popularity: 1, text: "johns"),
        ]
        #expect(keys.shuffled().sorted() == [keys[0], keys[3], keys[2], keys[1], keys[4]])
        let same = PrefixKey(key: "jordan", popularity: 9, text: "Jordan")
        #expect(!(keys[0] < same))
    }

    @Test
    internal func `D-237 each text is given once, at its best place, up to the count`() {
        let keys = [
            PrefixKey(key: "peabodyma", popularity: 64, text: "Peabody, Massachusetts"),
            PrefixKey(key: "peabody", popularity: 80, text: "Peabody"),
            PrefixKey(key: "peabodymassachusetts", popularity: 64, text: "Peabody, Massachusetts"),
            PrefixKey(key: "peabodys", popularity: 1, text: "Peabodys"),
        ]
        #expect(
            PrefixKey.texts(of: keys, count: 5)
                == ["Peabody", "Peabody, Massachusetts", "Peabodys"])
        #expect(PrefixKey.texts(of: keys, count: 1) == ["Peabody"])
        #expect(PrefixKey.texts(of: [], count: 5).isEmpty)
    }

    @Test
    internal func `D-404 the matcher gives its prefix matches with what ranks them`() throws {
        var list = SearchKeyList()
        try list.append(key: "zelda", popularity: 90, display: "Zelda")
        try list.append(key: "zeldas", popularity: 95, display: "Zeldas")
        list.finish()
        let matcher = KeyMatcher(list: list)
        #expect(
            matcher.prefixKeys(of: "Zel", count: 5) == [
                PrefixKey(key: "zeldas", popularity: 95, text: "Zeldas"),
                PrefixKey(key: "zelda", popularity: 90, text: "Zelda"),
            ])
        #expect(matcher.prefixKeys(of: "x", count: 5).isEmpty)
    }
}
