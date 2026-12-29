import Testing

@testable import PronounceKit

/// Tests of the edges of how a name in pinyin is read (REQ-CONV-7, D-488, P-PIN-2, R8-24).
internal struct PinyinReadingEdgeTests {
    @Test(arguments: [(5, true), (6, true), (7, false)])
    internal func `P-PIN-2 at most 6 syllables between two hyphens, apostrophes, or spaces`(
        syllables: Int, isRead: Bool
    ) {
        let piece = String(repeating: "ba", count: syllables)
        #expect((PinyinReading(piece) != nil) == isRead)
        // Each piece of a name has its own six, so that twelve in two pieces are read.
        let long = String(repeating: "ba", count: 6)
        #expect((PinyinReading("\(long)-\(piece)") != nil) == isRead)
        #expect((PinyinReading("\(long) \(piece)") != nil) == isRead)
    }

    @Test
    internal func `D-488 a word that needs an apostrophe is not clearly pinyin`() {
        // The only cut of Zhonge, zhong and e, wants Zhong'e.
        #expect(PinyinReading(clearly: "Zhonge") == nil)
        #expect(PinyinReading.guess(of: "Zhonge") == nil)
        #expect(PinyinReading(clearly: "Zhongguo") != nil)
    }
}
