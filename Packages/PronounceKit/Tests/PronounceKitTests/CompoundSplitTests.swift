import Testing

@testable import PronounceKit

/// Tests of a compound's splits (`07` §3, REQ-WF-4, P-WF-2, D-246).
internal struct CompoundSplitTests {
    /// The splits of a key among some keys, as "first+second".
    ///
    /// - Parameters:
    ///   - key: The query's key.
    ///   - keys: The keys and their popularity.
    /// - Returns: The splits, in order.
    private static func splits(_ key: String, among keys: [String: Int]) -> [String] {
        CompoundSplit.ranked(of: key) { keys[$0] }.map { $0.first + "+" + $0.second }
    }

    @Test
    internal func `D-246 the split whose rarer part is most popular comes first`() {
        let keys = ["web": 117, "store": 128, "webs": 69, "tore": 85]
        #expect(Self.splits("webstore", among: keys) == ["web+store", "webs+tore"])
    }

    @Test
    internal func `D-246 on a tie, the split whose shorter part is longest, then the first`() {
        let keys = ["abc": 50, "defgh": 50, "abcd": 50, "efgh": 50, "abcde": 50, "fgh": 50]
        #expect(Self.splits("abcdefgh", among: keys) == ["abcd+efgh", "abc+defgh", "abcde+fgh"])
    }

    @Test
    internal func `P-WF-2 each part has at least three letters`() {
        let keys = ["ab": 200, "cdef": 200, "abc": 10, "def": 10, "abcd": 10, "ef": 200]
        #expect(Self.splits("abcdef", among: keys) == ["abc+def"])
        #expect(Self.splits("abcde", among: ["ab": 1, "cde": 1, "abc": 1, "de": 1]).isEmpty)
    }
}
