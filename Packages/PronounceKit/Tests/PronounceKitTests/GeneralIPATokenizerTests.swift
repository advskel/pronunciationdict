import Testing

@testable import PronounceKit

/// Tests of the readings D-199 and D-216 added to `03` §3.1's table, which the tokenizer and the
/// reader's optional parts give.
internal struct GeneralIPATokenizerTests {
    /// Reads a string into each of its readings.
    ///
    /// - Parameter text: The string.
    /// - Returns: The text of each reading.
    /// - Throws: `NotationError` when it cannot be read.
    private static func readings(_ text: String) throws -> [String] {
        try GeneralIPAReader.readings(of: text).map(\.text)
    }

    @Test
    internal func `D-199 an optional schwa before n, l, or m gives one reading, with it`() throws {
        #expect(try Self.readings("/ˈɹʌʃ(ə)n/") == ["ˈɹʌʃən"])
        #expect(try Self.readings("/kənˈdɪʃ(ə)n/") == ["kənˈdɪʃən"])
        #expect(try Self.readings("/ˈlɛdʒəb(ə)l/") == ["ˈlɛdʒəbəl"])
        #expect(try Self.readings("/ˈɹɪð(ə)m/") == ["ˈɹɪðəm"])
        // Elsewhere an optional schwa still gives both readings.
        #expect(try Self.readings("/ˈmɛm(ə)ɹi/") == ["ˈmɛməɹi", "ˈmɛmɹi"])
    }

    @Test
    internal func `D-216 ɪər, ɛər, and ʊər read as ɪɹ, ɛɹ, and ʊɹ`() throws {
        #expect(try Self.readings("/ˈsɪəɹʃə/") == ["ˈsɪɹʃə"])
        #expect(try Self.readings("/skwɛə(ɹ)/") == ["skwɛɹ"])
        #expect(try Self.readings("/tʊər/") == ["tʊɹ"])
        #expect(try Self.readings("/bɪə˞d/") == ["bɪɹd"])
        // After aɪ or aʊ the schwa is its own syllable.
        #expect(try Self.readings("/ˈaɪəɹɪʃ/") == ["ˈaɪəɹɪʃ"])
    }
}
