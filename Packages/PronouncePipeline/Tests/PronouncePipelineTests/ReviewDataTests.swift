import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the accepted answers of the review, `data/review/` (REQ-REV-2, REQ-REV-3).
internal struct ReviewDataTests {
    /// The folder.
    private static let folder = EvaluationTests.repository.appendingPathComponent(
        PipelineConstants.reviewFolder)

    /// The chunks of `search` that hold fewer answers than P-REV-11 allows: the answers of agents
    /// whose web search had failed were taken out after the check, and their lines asked again
    /// (`docs/history.md`, M31).
    private static let askedAgain = Set(
        [11, 34, 39, 41, 42, 43, 45, 47, 49, 50, 53, 54, 55, 57, 60, 62, 66, 68, 70, 71, 93]
            .map { ReviewChunkName(list: .search, number: $0).description })

    /// The log's lines.
    ///
    /// - Returns: The lines.
    /// - Throws: An error if a line is not a log line.
    private static func logLines() throws -> [CategoryLogLine] {
        try CategoryLines.read(
            folder.appendingPathComponent(PipelineConstants.generatedLog), path: "log")
    }

    /// The fingerprints of the lines an accepted chunk of `say` covered, as its file has them.
    ///
    /// - Parameter name: The chunk.
    /// - Returns: The file's lines.
    /// - Throws: An error if there is no such file.
    private static func covered(by name: ReviewChunkName) throws -> [String] {
        let file = "\(name).\(PipelineConstants.reviewFingerprintsExtension)"
        return try String(contentsOf: folder.appendingPathComponent(file), encoding: .utf8)
            .split(separator: "\n").map(String.init)
    }

    /// Whether a text is a hash of some digits, as fingerprints and identities are written.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - digits: How many digits it has.
    /// - Returns: True when it is.
    private static func isHash(_ text: String, digits: Int) -> Bool {
        text.utf8.count == digits
            && text.utf8.allSatisfy { byte in
                (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte)
                    || (UInt8(ascii: "a")...UInt8(ascii: "f")).contains(byte)
            }
    }

    /// Whether a text is a pronunciation as it is stored.
    ///
    /// - Parameter ipa: The text.
    /// - Returns: True when it is.
    private static func isStored(_ ipa: String) -> Bool {
        (try? AmericanIPA(ipa))?.text == ipa
    }

    /// The accepted chunks of a list, with their answers.
    ///
    /// - Parameter list: The list.
    /// - Returns: The chunks; none for a list not asked yet.
    /// - Throws: An error if a file cannot be read.
    internal static func chunks<Answer: Decodable>(of list: ReviewList) throws
        -> [(name: String, answers: [Answer])]
    {
        try ReviewChunkName.accepted(list, in: folder).map { name in
            (
                name.description,
                try CategoryLines.read(
                    folder.appendingPathComponent("\(name).jsonl"), path: name.description)
            )
        }
    }

    /// The number of answers in each accepted chunk of every list.
    ///
    /// - Returns: The numbers, by the chunk's name.
    /// - Throws: An error if a file cannot be read.
    private static func counts() throws -> [String: Int] {
        var counts: [String: Int] = [:]
        for name in ReviewList.allCases.flatMap({ ReviewChunkName.accepted($0, in: folder) }) {
            let text = try String(
                contentsOf: folder.appendingPathComponent("\(name).jsonl"), encoding: .utf8)
            counts[name.description] = text.split(separator: "\n").count
        }
        return counts
    }

    @Test
    internal func `REQ-REV-3 every accepted answer keeps the rules, one for a word`() throws {
        var seen: Set<ExactText> = []
        let chunks: [(name: String, answers: [SenseAnswer])] = try Self.chunks(of: .wordSenses)
        for chunk in chunks {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.spelling)"
                #expect(seen.insert(ExactText(answer.spelling)).inserted, "\(place) is given twice")
                #expect(answer.groups.count != 1, "\(place)")
                for group in answer.groups {
                    let sense = group.parts.compactMap(PronunciationTag.init(code:))
                    #expect(
                        !sense.isEmpty && sense.count == group.parts.count && Entry.isSense(sense),
                        "\(place)")
                    #expect(!group.sounds.isEmpty, "\(place)")
                    for sound in group.sounds where sound.lang == nil {
                        #expect(Self.isStored(sound.ipa), "\(place)")
                    }
                }
            }
        }
    }

    @Test
    internal func `REQ-REV-3 every chunk is in the log once, with as many answers`() throws {
        let log = try Self.logLines()
        let counts = try Self.counts()
        #expect(log.count == counts.count)
        #expect(Set(log.map(\.chunk)).count == log.count)
        for line in log {
            #expect(counts[line.chunk] == line.kept, "\(line.chunk)")
            #expect(
                Double(line.right) >= PipelineConstants.reviewFewestRight * Double(line.hidden),
                "\(line.chunk)")
        }
    }

    @Test
    internal func `P-REV-11 every log line has its list's model and effort, and adds up`() throws {
        var versions: [ReviewList: Int] = [:]
        for list in ReviewList.allCases {
            versions[list] = try InstructionsVersion.read(
                file: list.instructions,
                folder: PipelineConstants.reviewFolder,
                root: EvaluationTests.repository
            )
        }
        for line in try Self.logLines() {
            let name = try #require(ReviewChunkName(line.chunk), "\(line.chunk)")
            #expect(line.model == PipelineConstants.reviewModel, "\(name)")
            #expect(
                PipelineConstants.reviewEfforts(for: name.list).contains(line.effort), "\(name)")
            #expect((1...(versions[name.list] ?? 1)).contains(line.instructions), "\(name)")
            #expect(line.hidden == name.list.hiddenLines, "\(name)")
            #expect((0...line.hidden).contains(line.right), "\(name)")
            // A line whose answer is what we have leaves its fingerprint only (REQ-REV-14).
            let answered =
                name.list.savesFingerprints ? try Self.covered(by: name).count : line.kept
            let failures = line.asked - line.hidden - answered
            let most = PipelineConstants.reviewLargestFailure * Double(line.asked)
            #expect(
                failures >= 0
                    && (Double(failures) <= most || Self.askedAgain.contains(line.chunk)),
                "\(name)")
        }
    }

    @Test
    internal func `REQ-REV-3 data review holds only chunks, their lines, and the instructions`()
        throws
    {
        var known = Set(ReviewList.allCases.map(\.instructions) + [PipelineConstants.generatedLog])
        for list in ReviewList.allCases {
            for name in ReviewChunkName.accepted(list, in: Self.folder) {
                known.insert("\(name).\(PipelineConstants.recordsExtension)")
                if list.savesFingerprints {
                    known.insert("\(name).\(PipelineConstants.reviewFingerprintsExtension)")
                }
            }
        }
        let files = try FileManager.default.contentsOfDirectory(atPath: Self.folder.path)
        #expect(Set(files).symmetricDifference(known).isEmpty)
    }

    @Test(arguments: [ReviewList.contexts, .search])
    internal func `REQ-REV-9 every accepted answer about a description keeps the rules`(
        _ list: ReviewList
    ) throws {
        // One left open is asked once more, with the second round of evidence (D-449).
        var seen: [DescriptionKey: DescriptionAnswer] = [:]
        let chunks: [(name: String, answers: [DescriptionAnswer])] = try Self.chunks(of: list)
        for chunk in chunks {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.spelling)"
                let before = seen.updateValue(answer, forKey: answer.key)
                #expect(
                    before.map { $0.judgment == .open && $0.round == nil } != false,
                    "\(place) is given twice")
                // D-406: the AI writes nothing about a person.
                #expect(EntryKind(code: answer.kind).map { $0 != .person } == true, "\(place)")
                let isLinked = answer.link.map(DescriptionAnswer.isLink)
                #expect(isLinked == (answer.judgment == .open ? nil : true), "\(place)")
                let isCorrection = answer.correction.map { text in
                    DescriptionAnswer.isCorrection(text, of: answer.description)
                }
                #expect(isCorrection == (answer.judgment == .corrected ? true : nil), "\(place)")
            }
        }
    }

    @Test(arguments: [ReviewList.order, .say])
    internal func `REQ-REV-6 every accepted answer about a spelling keeps the rules`(
        _ list: ReviewList
    ) throws {
        var seen: Set<String> = []
        for name in ReviewChunkName.accepted(list, in: Self.folder) {
            let answers: [SpellingAnswer] = try CategoryLines.read(
                Self.folder.appendingPathComponent("\(name).jsonl"), path: "\(name)")
            for answer in answers {
                let place = "\(name): \(answer.key)"
                #expect(
                    Self.isHash(answer.fingerprint, digits: PipelineConstants.fingerprintDigits),
                    "\(place)")
                #expect(seen.insert(answer.fingerprint).inserted, "\(place) is given twice")
                #expect(try SavedAnswerCheck.keepsRules(answer), "\(place)")
                #expect(!answer.isEmpty || list == .order, "\(place)")
                let sounds =
                    answer.additions.map(\.ipa) + answer.doubts + answer.sounds.values
                    + [answer.ipa].compactMap(\.self)
                #expect(sounds.allSatisfy(Self.isStored), "\(place)")
            }
            guard list.savesFingerprints else {
                continue
            }
            // REQ-REV-14: the lines covered, each once, those of the answers among them.
            let covered = try Self.covered(by: name)
            #expect(
                covered.allSatisfy { print in
                    Self.isHash(print, digits: PipelineConstants.fingerprintDigits)
                }, "\(name)")
            #expect(Set(covered).count == covered.count, "\(name)")
            #expect(Set(covered).isSuperset(of: answers.map(\.fingerprint)), "\(name)")
        }
    }

    @Test
    internal func `REQ-REV-10 every accepted look names its change once`() throws {
        var seen: Set<String> = []
        let chunks: [(name: String, answers: [LookAnswer])] = try Self.chunks(of: .looks)
        for chunk in chunks {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.spelling)"
                #expect(
                    Self.isHash(answer.identity, digits: PipelineConstants.lookDigits), "\(place)")
                #expect(seen.insert(answer.identity).inserted, "\(place) is given twice")
                #expect(ReviewList(rawValue: answer.list) != nil, "\(place)")
            }
        }
    }

    @Test
    internal func `REQ-REV-15 every accepted answer about a sound names valid ones`() throws {
        var seen: Set<String> = []
        let chunks: [(name: String, answers: [SoundAnswer])] = try Self.chunks(of: .sounds)
        for chunk in chunks {
            for answer in chunk.answers {
                let place = "\(chunk.name): \(answer.spelling)"
                #expect(seen.insert(answer.identity).inserted, "\(place) is given twice")
                #expect(
                    Self.isHash(answer.identity, digits: PipelineConstants.lookDigits), "\(place)")
                #expect(answer.own == nil || answer.right.isEmpty, "\(place)")
                #expect(Set(answer.right).count == answer.right.count, "\(place)")
                let sounds = answer.right + [answer.own].compactMap(\.self)
                #expect(sounds.allSatisfy(Self.isStored), "\(place)")
            }
        }
    }

    @Test(arguments: ["", "-contexts", "-search", "-order", "-say", "-looks", "-sounds"])
    internal func `REQ-REV-2 no example of the instructions is a word of the evaluation set`(
        _ list: String
    ) throws {
        let text = try String(
            contentsOf: Self.folder.appendingPathComponent("INSTRUCTIONS\(list).md"),
            encoding: .utf8)
        var examples: Set<String> = []
        for match in text.matches(of: try Regex(#"\*([^*\n]+)\*"#)) {
            examples.insert(String(match.output[1].substring ?? ""))
        }
        // The lines given: "number | spelling | what is known of it".
        for line in text.split(separator: "\n") {
            let cells = line.components(separatedBy: PipelineConstants.lineSeparator)
            if cells.count > 2, Int(cells[0]) != nil {
                examples.insert(cells[1])
            }
        }
        #expect(examples.count > 3)
        let words = try EvaluationSet.read(root: EvaluationTests.repository)
            .map { $0.record.spelling.lowercased() }
        let shared = Set(examples.map { $0.lowercased() }).intersection(words)
        #expect(shared.isEmpty, "\(shared)")
        // D-312: the AI's maker and its model have no place in what is asked.
        #expect(!text.contains("Anthropic") && !text.contains("Opus"))
    }
}
