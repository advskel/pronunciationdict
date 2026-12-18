import Testing

@testable import PronounceKit

/// Tests of the packed key list (REQ-SRCH-1).
internal struct SearchKeyListTests {
    @Test
    internal func `REQ-SRCH-1 the list keeps each key's popularity and display text`() throws {
        var list = SearchKeyList()
        try list.append(key: "james", popularity: 200, display: "James")
        try list.append(key: "jamesbay", popularity: 300, display: "jamesbay")
        try list.append(key: "ǃkung", popularity: 1, display: "ǃKung")
        list.finish()
        #expect(list.count == 3)
        #expect(list.key(at: 0) == "james")
        #expect(list.display(at: 0) == "James")
        #expect(list.display(at: 1) == "jamesbay")
        #expect(list.popularity(at: 1) == 255)
        #expect(list.key(at: 2) == "ǃkung")
        #expect(list.keyLength(at: 2) == 5)
        #expect(list.byteCount >= "jamesjamesbayǃkungJamesǃKung".utf8.count)
    }

    @Test
    internal func `REQ-READ-2 keys out of code-point order or empty are refused`() throws {
        var list = SearchKeyList()
        try list.append(key: "b", popularity: 1, display: "b")
        #expect(throws: SearchKeyListError.outOfOrder("a")) {
            try list.append(key: "a", popularity: 1, display: "a")
        }
        #expect(throws: SearchKeyListError.outOfOrder("b")) {
            try list.append(key: "b", popularity: 1, display: "b")
        }
        #expect(throws: SearchKeyListError.emptyKey) {
            try list.append(key: "", popularity: 1, display: "")
        }
        // Code-point order: z (U+007A) before é (U+00E9).
        try list.append(key: "z", popularity: 1, display: "z")
        try list.append(key: "é", popularity: 1, display: "é")
        #expect(list.count == 3)
    }
}
