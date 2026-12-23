import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of reading a private reference by its table, on invented notations (REQ-EVAL-7, D-445).
internal struct ReferenceReaderTests {
    /// The sounds of one row's first group, as text.
    ///
    /// - Parameters:
    ///   - line: The row's line.
    ///   - table: The table.
    /// - Returns: The sounds; none when the row has no group with a sound.
    /// - Throws: `PipelineError` when the table is refused.
    private static func sounds(_ line: String, table: String = CompareFixture.secondTable) throws
        -> [String]
    {
        try CompareFixture.rows([line], table: table).first?.sounds.map(\.text) ?? []
    }

    @Test
    internal func `REQ-EVAL-7 symbols are read by the table, the longest first`() throws {
        let first = CompareFixture.firstTable
        #expect(try Self.sounds("zam\t*zAm", table: first) == ["zæm"])
        #expect(try Self.sounds("zaam\t*zAAmII", table: first) == ["ˈzɑmi"])
        #expect(try Self.sounds("zix\t*zIXU", table: first) == ["ˈzɪksə"])
        // An accent may be composed in one file and not in the other.
        let accented = first + "symbol\te\u{301}\tɔ\n"
        #expect(try Self.sounds("zem\t*z\u{E9}m", table: accented) == ["zɔm"])
        // A symbol the table does not have leaves the form out, and not the others.
        #expect(try Self.sounds("zam\t*z9m=*zEm", table: first) == ["zɛm"])
    }

    @Test
    internal func `REQ-EVAL-7 an optional part is read with it, then without it`() throws {
        #expect(try Self.sounds("palmo\t^p2<l>.m6") == ["ˈpɑlmoʊ", "ˈpɑmoʊ"])
        #expect(try Self.sounds("palmo\t^p2<l.m6").isEmpty)
        #expect(try Self.sounds("palmo\t^p2l>.m6").isEmpty)
        #expect(try Self.sounds("palmo\t^p2<<l>>.m6").isEmpty)
        #expect(try Self.sounds("palmo\t^<p><l><m><n><s><t>2.m6").isEmpty)
    }

    @Test
    internal func `REQ-EVAL-7 a stress of either kind is primary when it is the last`() throws {
        #expect(try Self.sounds("tabino\t%t1.b5%n6") == ["ˌtæbiˈnoʊ"])
        #expect(try Self.sounds("tabino\t%t1.b5_n6").isEmpty)
        #expect(try Self.sounds("tabino\t^t1.b5_n6") == ["ˈtæbiˌnoʊ"])
    }

    @Test
    internal func `REQ-EVAL-7 a consonant that is a syllable gets its vowel`() throws {
        let first = CompareFixture.firstTable
        #expect(try Self.sounds("bitn\t*bItn", table: first) == ["ˈbɪtən"])
        #expect(try Self.sounds("bitnhol\t*bItn_hOl", table: first) == ["ˈbɪtənˌhoʊl"])
        #expect(try Self.sounds("bitls\t*bItls", table: first) == ["ˈbɪtəls"])
        #expect(try Self.sounds("bitla\t*bItlU", table: first) == ["ˈbɪtlə"])
        #expect(try Self.sounds("kiln\t*kIln", table: first) == ["kɪln"])
    }

    @Test
    internal func `REQ-EVAL-7 a partial form is completed from the one before it`() throws {
        #expect(try Self.sounds("tabino\tt7.^b5.n6, .^b1.n6") == ["təˈbinoʊ", "təˈbænoʊ"])
        #expect(try Self.sounds("tabino\tt7.^b5.n6, t2.") == ["təˈbinoʊ", "tɑˈbinoʊ"])
        // With no whole form before it, with both ends left out, or with too many syllables.
        #expect(try Self.sounds("tabino\t.^b1.n6").isEmpty)
        #expect(try Self.sounds("tabino\tt7.^b5.n6, .^b1.") == ["təˈbinoʊ"])
        #expect(try Self.sounds("tabino\t^b5.n6, .t1.b5.n6") == ["ˈbinoʊ"])
        // Without a mark between syllables nothing can be completed.
        #expect(
            try Self.sounds("tabino\ttU*bIInO=~nQ", table: CompareFixture.firstTable)
                == ["təˈbinoʊ"])
    }

    @Test
    internal func `REQ-EVAL-7 forms of another country and shorthand are left out`() throws {
        #expect(try Self.sounds("zam\tz1m, abroad z2m, z3m; z5m") == ["zæm", "zim"])
        #expect(try Self.sounds("zam\tz1m, far away z2m") == ["zæm"])
        #expect(try Self.sounds("zam\tz1m also z2m") == ["zæm", "zɑm"])
        #expect(try Self.sounds("zam\tz1m, quickly z2m, z3m") == ["zæm", "zɛm"])
        #expect(try Self.sounds("zam\tz1m#, z3m") == ["zɛm"])
        #expect(try Self.sounds("zam\tz1m--as in z2m") == ["zæm"])
    }

    @Test
    internal func `REQ-EVAL-7 a group's label says which use its sounds are for`() throws {
        let row = try #require(
            try CompareFixture.rows(
                ["zam\tz1m (thing (2), deed) / z2m (deed) / z3m (odd)"],
                table: CompareFixture.secondTable
            ).first)
        #expect(row.groups.map(\.partsOfSpeech) == [[.noun, .verb], [.verb]])
        #expect(row.sounds.map(\.text) == ["zæm", "zɑm"])
        #expect(row.kinds.isEmpty)
    }

    @Test
    internal func `REQ-EVAL-7 a row about one person or place says which`() throws {
        let rows = try CompareFixture.rows(
            ["Zam@Bob\t*zAm", "Zem\t*zEm (man)", "Zim\t*zIm (spot)", "Zom\t*zOm (man) || *zQm"],
            table: CompareFixture.firstTable
        )
        #expect(rows.map(\.spelling) == ["Zam", "Zem", "Zim", "Zom"])
        #expect(rows.map(\.about) == ["Bob", nil, nil, nil])
        #expect(rows.map(\.kinds) == [[], [.person, .name], [.place], []])
    }

    @Test
    internal func `REQ-EVAL-7 affixes, comments, and half-given phrases are left out`() throws {
        let rows = try CompareFixture.rows(
            ["# zam\t*zAm", "~zam\t*zAm", "zam~\t*zAm", "no tab", "!\t*zAm", "zam pito\t*pIItO"],
            table: CompareFixture.firstTable
        )
        // The phrase stays, without a sound, since the dictionary may lack it.
        #expect(rows.map(\.spelling) == ["zam pito"])
        #expect(rows.first?.sounds.isEmpty == true)
        let whole = try Self.sounds("zam pito\t_zAm *pIItO", table: CompareFixture.firstTable)
        #expect(whole == ["ˌzæm ˈpitoʊ"])
    }

    @Test
    internal func `REQ-PIPE-3 a table that breaks a rule is refused`() {
        let needed = "file\tx\nplace\tfirst\nprimary\t*\nsymbol\tA\tæ\n"
        #expect(throws: Never.self) { try ReferenceTable(text: needed, path: "t") }
        for text in [
            "", needed + "nothing\tx\n", needed + "label\tx\n", needed + "label\tx\tthing\n",
            needed + "label\tx\tstressed\n", needed + "symbol\tB\tq\n", needed + "groups\t\n",
            needed.replacingOccurrences(of: "first", with: "third"),
        ] {
            #expect(throws: PipelineError.self) { try ReferenceTable(text: text, path: "t") }
        }
    }
}
