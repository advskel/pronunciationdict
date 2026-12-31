import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of reading the drop list, `data/drops.tsv` (REQ-MRG-10, D-188, D-209).
internal struct DropListTests {
    /// The repository's folder, found from this file's place in it.
    private static let repository = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// A row that is as the format says: *gnocchi*'s humorous pronunciation in Wiktionary.
    private static let row = [
        "gnocchi", "word", "", "en-US", "ɡəˈnɑktʃi", "wiktionary", "humorous",
        "https://en.wiktionary.org/wiki/gnocchi#Pronunciation", "2026-12-16",
    ]

    /// The row with one column changed.
    ///
    /// - Parameters:
    ///   - column: The column's name.
    ///   - text: Its new text.
    /// - Returns: The row's columns.
    private static func row(_ column: String, _ text: String) -> [String] {
        var changed = row
        if let index = PipelineConstants.dropListColumns.firstIndex(of: column) {
            changed[index] = text
        }
        return changed
    }

    /// The reason a list with these rows is refused, with its line.
    ///
    /// - Parameter rows: The rows after the header.
    /// - Returns: The line and the reason, or nil when the list is read.
    private static func refusal(of rows: [[String]]) -> String? {
        do throws(PipelineError) {
            _ = try DropList.read(BuildFixture.dropList(rows), file: "drops.tsv")
            return nil
        } catch {
            return error.description
        }
    }

    @Test
    internal func `D-188 a row names an entry, a pronunciation, a source, and its evidence`() throws
    {
        let place = [
            "Peabody", "place", "Peabody, Massachusetts", "en-US", "ˈpiˌbɑdi", "moby", "wrong",
            "https://example.org/mpron.txt#L12", "2026-12-16",
        ]
        let list = try DropList.read(BuildFixture.dropList([Self.row, place]), file: "drops.tsv")
        #expect(list.rows.map(\.line) == [2, 3])
        let first = try #require(list.rows.first)
        #expect(first.spelling == "gnocchi" && first.kind == .word && first.context.isEmpty)
        #expect(first.language.isAmericanEnglish && first.ipa == "ɡəˈnɑktʃi")
        #expect(first.source == PipelineConstants.wiktionary && first.reason == "humorous")
        #expect(first.link.hasSuffix("#Pronunciation") && first.checked == "2026-12-16")
        #expect(list.rows.last?.context == "Peabody, Massachusetts")
        // A list with only its header drops nothing.
        #expect(try DropList.read(BuildFixture.dropList([]), file: "drops.tsv").rows.isEmpty)
        #expect(DropList.empty.rows.isEmpty)
    }

    @Test
    internal func `D-188 a header that is not the format's fails with line 1`() {
        let header = PipelineConstants.dropListColumns
        let wrong = [
            "", "spelling\tkind\n", header.joined(separator: ",") + "\n",
            header.dropLast().joined(separator: "\t") + "\n",
            header.joined(separator: "\t").uppercased() + "\n",
        ]
        for text in wrong {
            #expect {
                try DropList.read(text, file: "drops.tsv")
            } throws: { error in
                guard case PipelineError.invalidRecord("drops.tsv", 1, let reason) = error else {
                    return false
                }
                return reason.contains("spelling, kind, context, lang, ipa, source, reason, link")
            }
        }
    }

    @Test
    internal func `D-188 a row that is not as the format says fails with its line`() {
        let prefix = "drops.tsv, line 2: "
        #expect(Self.refusal(of: [Self.row.dropLast()]) == prefix + "the row has 8 columns, not 9")
        #expect(Self.refusal(of: [Self.row + ["x"]]) == prefix + "the row has 10 columns, not 9")
        #expect(Self.refusal(of: [[""]]) == prefix + "the row has 1 columns, not 9")
        for column in ["spelling", "ipa", "reason"] {
            #expect(
                Self.refusal(of: [Self.row(column, "")])
                    == prefix + "the column \(column) is empty where the format needs it")
        }
        let wrong = [
            ("kind", "thing"), ("kind", ""), ("context", "Rome, Italy"), ("lang", "e"),
            ("source", "goodreads"), ("source", ""), ("link", "http://example.org/"),
            ("link", "https://"), ("link", "https://example.org/a b"), ("link", ""),
            ("checked", "2026-13-40"), ("checked", "December 16, 2026"), ("checked", ""),
        ]
        for (column, text) in wrong {
            let reason = Self.refusal(of: [Self.row(column, text)])
            #expect(
                reason?.hasPrefix(prefix + "the column \(column) ") == true, "\(column): \(text)")
        }
        // A specific entry is named by its context, which a word or a name never has.
        var place = Self.row("kind", "place")
        #expect(Self.refusal(of: [place])?.contains("the column context is empty") == true)
        place[2] = "Rome, Italy"
        #expect(Self.refusal(of: [place]) == nil)
    }

    @Test
    internal func `REQ-MRG-10 a date checked that is not a real date fails with its line`() {
        let prefix = "drops.tsv, line 2: the column checked cannot be "
        for text in ["2026-02-30", "2026-12-16x", "26-12-16", "2026-12-1", " 2026-12-16"] {
            #expect(Self.refusal(of: [Self.row("checked", text)]) == prefix + "\"\(text)\"")
        }
        #expect(Self.refusal(of: [Self.row("checked", "2024-02-29")]) == nil)
    }

    @Test
    internal func `D-188 two rows never name the same pronunciation of the same entry`() {
        let again = Self.row("reason", "another reason")
        #expect(
            Self.refusal(of: [Self.row, again])
                == "drops.tsv, line 3: an earlier row names the same pronunciation of the same "
                + "entry")
        #expect(Self.refusal(of: [Self.row, Self.row("ipa", "ˈɡnɑktʃi")]) == nil)
    }

    @Test
    internal func `D-209 the repository's drop list holds the rows the owner approved`() throws {
        let list = try DropList.read(root: Self.repository)
        #expect(list.file == "data/drops.tsv")
        #expect(
            list.rows.prefix(4).map { "\($0.spelling) \($0.ipa) \($0.source)" } == [
                "gnocchi ɡəˈnɑktʃi wiktionary", "gnocchi ˈɡnɑktʃi wiktionary",
                "Gerhard Jahn ˈjɑn ɡhɛɹhɑɹt moby", "Charles De Gaulle ˌdʊ ˈɡoʊl moby",
            ])
        // D-234: Moby's 32 rows of another word follow, among them *Anderson* suˈlɑm,
        // then *Husseini* and *Pavin*, which a dictionary shows wrong.
        let others = list.rows.dropFirst(4).prefix(34)
        #expect(others.count == 34)
        #expect(others.allSatisfy { $0.source == PipelineConstants.moby })
        #expect(others.contains { $0.spelling == "Anderson" && $0.ipa == "suˈlɑm" })
        // D-276: R3-37's row, Wikipedia's *Jonesboro* under the spelling *Jones*, then D-385's,
        // Misaki (silver)'s one-syllable *slainte*.
        let two = list.rows.dropFirst(38).prefix(2)
        #expect(
            two.map { "\($0.spelling) \($0.context) \($0.source)" } == [
                "Jones Jonesboro, Arkansas wikipedia", "slainte  misaki_silver",
            ])
        // D-414: R6's 101 more sounds that Wikipedia gives another word of a title (*Jones* was
        // there already), then the AI's sounds of nine fictional names.
        let last = list.rows.dropFirst(40).prefix(110)
        #expect(last.count == 110)
        #expect(last.prefix(101).allSatisfy { $0.source == PipelineConstants.wikipedia })
        #expect(last.suffix(9).allSatisfy { $0.source == PipelineConstants.generated })
        #expect(last.contains { $0.spelling == "George" && $0.ipa == "ɡuʒ" })
        // D-455: three spellings that are no word and no name; D-467: two sounds of CMUdict, one
        // of them under two spellings.
        #expect(
            list.rows.dropFirst(150).prefix(6).map { "\($0.spelling) \($0.source)" } == [
                "St. Resorts wikipedia", "Igot Gouzenko moby", "list of Yadavs generated",
                "shoebox cmudict", "dumbass cmudict", "dumb-ass cmudict",
            ])
        // D-487: plain mistakes in the sounds of eight Chinese names.
        #expect(
            list.rows.dropFirst(156).map { "\($0.spelling) \($0.ipa) \($0.source)" } == [
                "Ci ˌsiˈaɪ misaki_gold", "Ci ˌsiˈaɪ misaki_gold", "Qian dʒɪn cmudict",
                "Qian ˈkiˌɑn cmudict",
                "Qin kɪn cmudict", "Qi ki cmudict", "Ge dʒi moby", "Ru ˈɑɹˈju cmudict",
                "Xian zjɑn cmudict", "Xudong ˈzuˈdɔŋ cmudict", "Xudong ˈʒweɪˈdɔŋ cmudict",
                // D-540: the AI's Russian first name.
                "Leo Tolstoy ˌlɛv tɔlˈstɔɪ generated",
            ])
        let american = list.rows.allSatisfy(\.language.isAmericanEnglish)
        #expect(american)
        // D-188: a link to a file names the line.
        let moby = list.rows.filter { $0.source == PipelineConstants.moby }
        #expect(moby.allSatisfy { $0.link.contains("mpron.txt#L") })
        // The fixture has a drop list of its own, so the gate runs the path (D-119).
        let fixture = Self.repository.appendingPathComponent(PipelineConstants.fixturesFolder)
            .appendingPathComponent(PipelineConstants.fixtureDropList)
        let text = try String(contentsOf: fixture, encoding: .utf8)
        #expect(try DropList.read(text, file: "drops.tsv").rows.map(\.spelling).contains("gnocchi"))
    }

    @Test
    internal func `REQ-PIPE-3 a missing drop list fails plainly`() throws {
        let root = try TemporaryRoot()
        #expect(throws: PipelineError.missingInput("data/drops.tsv")) {
            try DropList.read(root: root.url)
        }
        try root.write(Data([0xFF, 0xFE]), to: PipelineConstants.dropListPath)
        #expect(throws: PipelineError.missingInput("data/drops.tsv")) {
            try DropList.read(root: root.url)
        }
    }
}
