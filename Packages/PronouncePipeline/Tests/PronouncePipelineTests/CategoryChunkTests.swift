import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the category chunks: how they are written, answered, judged, and saved (REQ-CAT-2,
/// REQ-CAT-6, P-CAT-2 to -5, D-406).
internal struct CategoryChunkTests {
    /// Ten hidden lines, five words and five places.
    private static let hidden: [CategoryControl] =
        (0..<5).map { CategoryControl(question: question("word\($0)"), expected: .word) }
        + (0..<5).map { CategoryControl(question: question("Place\($0)"), expected: .place) }

    /// The right answers of the hidden lines, numbered from 1.
    private static var rightAnswers: [CategoryAnswerLine?] {
        hidden.enumerated().map { index, line in
            answer(index + 1, line.question.spelling, #"{"kind": "\#(line.expected ?? "")"}"#)
        }
    }

    /// A question about a spelling.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - popularity: Its popularity.
    /// - Returns: The question.
    private static func question(_ spelling: String, popularity: Int = 1) -> CategoryQuestion {
        CategoryQuestion(
            list: .spellings,
            key: spelling.lowercased(),
            spelling: spelling,
            context: "",
            sounds: ["sɪmp", "lid"],
            known: ["name (surname)", "place: X"],
            popularity: popularity
        )
    }

    /// An answer line for a spelling.
    ///
    /// - Parameters:
    ///   - number: The line's number.
    ///   - spelling: The spelling.
    ///   - meanings: The meanings, as JSON.
    /// - Returns: The answer.
    private static func answer(_ number: Int, _ spelling: String, _ meanings: String)
        -> CategoryAnswerLine?
    {
        let text = #"{"n": \#(number), "spelling": "\#(spelling)", "meanings": [\#(meanings)]}"#
        return try? JSONDecoder().decode(CategoryAnswerLine.self, from: Data(text.utf8))
    }

    @Test
    internal func `REQ-CAT-6 a line gives its number, its sounds, and what is known`() {
        #expect(
            CategoryChunk.line(of: Self.question("Simp"), number: 7)
                == "7 | Simp | 1 sɪmp, 2 lid | name (surname); place: X")
        let topic = CategoryQuestion(
            list: .topicEntries,
            key: "pikachu",
            spelling: "Pikachu",
            context: "Pikachu",
            sounds: ["ˈpikətʃu"],
            known: ["Pokémon species"],
            popularity: 64
        )
        #expect(
            CategoryChunk.line(of: topic, number: 1) == "1 | Pikachu | Pikachu | Pokémon species")
    }

    @Test
    internal func `P-CAT-4 eight of the hidden lines must be right`() {
        let right = CategoryCheck(lines: Self.hidden, answers: Self.rightAnswers)
        #expect(right.isAccepted)
        #expect(right.right == 10)
        // Hidden lines are never saved.
        #expect(right.spellings.isEmpty)
        var answers = Self.rightAnswers
        answers[0] = Self.answer(1, "word0", #"{"kind": "name"}, {"kind": "word"}"#)
        #expect(CategoryCheck(lines: Self.hidden, answers: answers).isAccepted)
        // Any of a name's meanings may be the kind; a word's main one must be.
        answers[5] = Self.answer(6, "Place0", #"{"kind": "name"}, {"kind": "place"}"#)
        let nine = CategoryCheck(lines: Self.hidden, answers: answers)
        #expect(nine.right == 9)
        #expect(nine.wrong.count == 1)
        answers[6] = Self.answer(7, "Place1", #"{"kind": "brand"}"#)
        #expect(CategoryCheck(lines: Self.hidden, answers: answers).isAccepted)
        answers[7] = Self.answer(8, "Place2", #"{"kind": "brand"}"#)
        #expect(!CategoryCheck(lines: Self.hidden, answers: answers).isAccepted)
    }

    @Test
    internal func `P-CAT-4 at most a tenth of the lines may fail`() {
        // Ten hidden lines, all right, and thirty others, of which some have no answer.
        let lines =
            Self.hidden + (0..<30).map { CategoryControl(asking: Self.question("ask\($0)")) }
        let answers = { (missing: Int) -> [CategoryAnswerLine?] in
            Self.rightAnswers
                + (0..<(30 - missing)).map { index in
                    Self.answer(index + 11, "ask\(index)", #"{"kind": "word"}"#)
                }
        }
        let four = CategoryCheck(lines: lines, answers: answers(4))
        #expect(four.failures == 4 && four.isAccepted)
        let five = CategoryCheck(lines: lines, answers: answers(5))
        #expect(five.failures == 5 && !five.isAccepted)
        #expect(five.right == 10)
    }

    @Test
    internal func `REQ-CAT-2 an answer that breaks a rule fails its line`() throws {
        let line = CategoryControl(asking: Self.question("nyquil"))
        let kept = { (spelling: String, meanings: String) in
            CategoryCheck(lines: [line], answers: [Self.answer(1, spelling, meanings)]).spellings
                .first
        }
        let good = try #require(
            kept("NyQuil", #"{"kind": "medicine", "detail": "Cold and flu medicine", "sound": 2}"#))
        #expect(good.spelling == "NyQuil")
        #expect(good.key == "nyquil")
        #expect(
            good.meanings == [
                CategoryMeaning(
                    kind: .medicine,
                    ipa: "lid",
                    detail: "Cold and flu medicine",
                    series: nil,
                    spelling: nil
                )
            ])
        #expect(kept("NyQuill", #"{"kind": "medicine"}"#) == nil)
        #expect(kept("NyQuil", #"{"kind": "topic"}"#) == nil)
        #expect(kept("NyQuil", #"{"kind": "potion"}"#) == nil)
        #expect(kept("NyQuil", #"{"kind": "fiction"}"#) == nil)
        #expect(kept("NyQuil", #"{"kind": "place", "sound": 3}"#) == nil)
        #expect(kept("NyQuil", "") == nil)
        // Of two places, the first is kept: one plain entry for each kind (REQ-ENT-2).
        #expect(
            kept("NyQuil", #"{"kind": "place"}, {"kind": "place", "detail": "Town"}"#)?.meanings
                == [
                    CategoryMeaning(
                        kind: .place, ipa: "sɪmp", detail: nil, series: nil, spelling: nil)
                ])
        let long = String(repeating: "x", count: PipelineConstants.longestCategoryDetail + 1)
        #expect(kept("NyQuil", #"{"kind": "place", "detail": "\#(long)"}"#) == nil)
    }

    @Test
    internal func `D-406 a description of a person, a word, or a name is not kept`() {
        let line = CategoryControl(asking: Self.question("mozart"))
        for kind in ["person", "word", "name"] {
            let meaning = #"{"kind": "\#(kind)", "detail": "Austrian composer"}"#
            let check = CategoryCheck(
                lines: [line], answers: [Self.answer(1, "Mozart", meaning)])
            #expect(check.spellings.first?.meanings.first?.detail == nil)
            #expect(check.spellings.count == 1)
        }
    }

    @Test
    internal func `REQ-CAT-6 a missing, doubled, or stray answer is a failure`() {
        let lines = [Self.question("a1"), Self.question("a2")].map(CategoryControl.init(asking:))
        let one = Self.answer(1, "a1", #"{"kind": "word"}"#)
        let check = CategoryCheck(
            lines: lines, answers: [one, one, nil, Self.answer(9, "a9", #"{"kind": "word"}"#)])
        // Line 1 twice, line 2 never, one line that is no answer, one to no line.
        #expect(check.failures == 4)
        #expect(check.failed.count == 2)
    }

    @Test
    internal func `REQ-CAT-6 chunks are written, resumed, judged, and saved`() throws {
        let root = try TemporaryRoot()
        try root.write(
            Data("# I\n\nVersion 4, December 21, 2026.\n".utf8),
            to: "data/categories/INSTRUCTIONS.md")
        let questions = (0..<3).map { Self.question("asked\($0)", popularity: 9 - $0) }
        try root.write(
            Data(CategoryLines.text(of: questions).utf8), to: PipelineConstants.uncategorizedPath)
        try root.write(
            Data(CategoryLines.text(of: Self.hidden).utf8),
            to: PipelineConstants.categoryControlsPath)
        let runner = CategoriesRunner(root: root.url)
        #expect(try runner.run(count: 1) == ["spellings-1: 13 lines (3 and 10 hidden)"])
        // The three are waiting, so nothing is left for another chunk.
        #expect(try runner.run(count: 1).last == "Nothing is left to ask (REQ-CAT-3).")
        let name = try #require(CategoryChunkName("spellings-1"))
        let chunk = CategoryChunk(name: name, root: root.url)
        let lines = try chunk.lines()
        #expect(try chunk.unanswered().count == 13)
        let answers = lines.enumerated().map { index, line in
            #"{"n": \#(index + 1), "spelling": "\#(line.question.spelling)", "#
                + #""meanings": [{"kind": "\#(line.expected ?? "brand")"}]}"#
        }
        let part = "data/work/categories/spellings-1.part-"
        try root.write(Data(answers.prefix(5).joined(separator: "\n").utf8), to: part + "1.jsonl")
        #expect(chunk.nextPartNumber == 2)
        #expect(try chunk.unanswered().count == 8)
        let check = CheckCategoriesRunner(root: root.url)
        #expect(throws: PipelineError.self) { try check.run(name, date: "2026-12-21") }
        #expect(chunk.parts.isEmpty)
        try root.write(Data(answers.joined(separator: "\n").utf8), to: part + "1.jsonl")
        let printed = try check.run(name, date: "2026-12-21")
        #expect(printed.first?.hasPrefix("spellings-1 accepted: 0 of 13 lines failed") == true)
        let saved = try CategoryAnswers.read(
            folder: root.url.appendingPathComponent("data/categories"), path: "data/categories")
        #expect(saved.spelling("asked0")?.meanings.map(\.kind) == [.brand])
        #expect(saved.spelling("place0") == nil)
        #expect(root.text("data/categories/log.jsonl")?.contains(#""instructions":4"#) == true)
        #expect(CategoryChunk.names(root: root.url).isEmpty)
        #expect(throws: PipelineError.self) { try check.run(name, date: "2026-12-21") }
    }

    @Test
    internal func `REQ-CAT-2 a chunk's name is its list and its number`() {
        #expect(CategoryChunkName("topics-12")?.description == "topics-12")
        for text in ["topics-0", "topics-01", "topics", "log", "words-1", "topics-1-2"] {
            #expect(CategoryChunkName(text) == nil)
        }
    }

    @Test
    internal func `REQ-CAT-2 a kind's code that names none reads as a word`() throws {
        let decoder = JSONDecoder()
        let meaning = try decoder.decode(
            CategoryMeaning.self, from: Data(#"{"kind": "potion", "ipa": "lid"}"#.utf8))
        #expect(meaning.kind == .word)
        #expect(meaning.context.isEmpty)
        let fiction = try decoder.decode(
            CategoryMeaning.self, from: Data(#"{"kind": "fiction", "ipa": "lid"}"#.utf8))
        #expect(fiction.kind == .fiction)
        #expect(fiction.context.isEmpty)
        let topic = try decoder.decode(
            TopicCategory.self,
            from: Data(#"{"kind": "potion", "spelling": "a", "context": "b"}"#.utf8))
        #expect(topic.kind == .word)
        // REQ-IDX-3: an entry of a key the step never saw stands first.
        let entryID = EntryID(mergeKey: "lead", kind: .word, context: "")
        #expect(CategoryOutcome().rank(of: entryID) == 0)
    }

    @Test
    internal func `REQ-CAT-6 a series table with a doubled or empty cell is refused`() throws {
        let root = try TemporaryRoot()
        let read = { (text: String) throws in
            try root.write(Data(text.utf8), to: "series.tsv")
            return try CategoryLines.series(
                root.url.appendingPathComponent("series.tsv"), path: "series.tsv")
        }
        #expect(
            try read("written\tseries\nMiddle Earth\tMiddle-earth\n") == [
                "Middle Earth": "Middle-earth"
            ])
        #expect(throws: PipelineError.self) { _ = try read("written\tseries\nA\tB\nA\tC\n") }
        #expect(throws: PipelineError.self) { _ = try read("written\tseries\nA\t\n") }
        #expect(throws: PipelineError.self) { _ = try read("a\tb\n") }
    }
}
