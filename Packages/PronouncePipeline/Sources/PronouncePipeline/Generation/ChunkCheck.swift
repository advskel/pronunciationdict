import Foundation
import PronounceKit

/// The judgment of one chunk's answers that `check-generated` makes (REQ-GEN-4, P-GEN-4, D-318).
///
/// An answer matches the line asked with its spelling's search key and its exact context; a
/// line with a context must be answered with a `place`, and one without with a `word` or a
/// `name`, or as D-403 says for the fictional names. A line asked fails when its answer is
/// missing, invalid (`08` §1), or given twice, and each answer that matches no line asked is one
/// more failure (D-318).
internal struct ChunkCheck: Sendable {
    /// The JSON field of a record's spelling.
    private static let spellingField = "spelling"

    /// The JSON field of a record's context.
    private static let contextField = "context"

    /// The lines asked, canaries included.
    internal let asked: Int

    /// How many failures there were (D-318).
    internal let failures: Int

    /// How many canaries were answered close (D-319).
    internal let closeCanaries: Int

    /// Whether the chunk is accepted (P-GEN-4).
    internal let isAccepted: Bool

    /// The records kept, in the order of the lines asked, canaries left out, each pronunciation
    /// with `reviewed` false (REQ-GEN-4, REQ-GEN-5, D-323).
    internal let kept: [Record]

    /// The lines asked that failed, canaries left out; their spellings go back to `gaps`.
    internal let failed: [GapLine]

    /// Judges a chunk's answers.
    ///
    /// - Parameters:
    ///   - lines: The lines asked, canaries included, in their order.
    ///   - canaries: The chunk's canaries.
    ///   - answers: The answer lines, the parts joined (D-314); blank lines are ignored.
    ///   - list: The list, which says what kinds an answer may have (D-403).
    internal init(lines: [GapLine], canaries: [Canary], answers: [String], list: GapList) {
        var found: [GapMatch: [Record?]] = [:]
        let lineMatches = Set(lines.map(\.match))
        var unasked = 0
        for answer in answers where !answer.allSatisfy(\.isWhitespace) {
            guard let match = Self.match(of: answer), lineMatches.contains(match) else {
                unasked += 1
                continue
            }
            let kinds = list.answerKinds(hasContext: !match.context.isEmpty)
            // REQ-ANS-3, D-479: of an answer of `world-names` the native part may be left out.
            let record =
                list == .worldNames
                ? WorldNameAnswer.record(answer) { Self.record($0, match: match, kinds: kinds) }
                : Self.record(answer, match: match, kinds: kinds)
            found[match, default: []].append(record)
        }
        let canaryMatches = Set(canaries.map(\.line.match))
        var keptRecords: [Record] = []
        var failedLines: [GapLine] = []
        var canaryAnswers: [GapMatch: Record] = [:]
        var failureCount = unasked
        for line in lines {
            let records = found[line.match] ?? []
            guard records.count == 1, let record = records[0] else {
                failureCount += 1
                if !canaryMatches.contains(line.match) {
                    failedLines.append(line)
                }
                continue
            }
            if canaryMatches.contains(line.match) {
                canaryAnswers[line.match] = record
            } else {
                keptRecords.append(Self.unreviewed(record, detail: line.detail))
            }
        }
        let close = canaries.count { canary in
            canaryAnswers[canary.line.match].map { Self.isClose($0, canary: canary) } ?? false
        }
        self.asked = lines.count
        failures = failureCount
        closeCanaries = close
        kept = keptRecords
        failed = failedLines
        // P-GEN-4: fewer close canaries than the floor, whatever the number of canaries, or more
        // than the share failing, rejects.
        isAccepted =
            close >= PipelineConstants.fewestCloseCanaries
            && Double(failureCount) <= PipelineConstants.largestFailedShare * Double(lines.count)
    }

    /// The match of an answer line, read before its checks.
    ///
    /// - Parameter answer: The line.
    /// - Returns: The search key of its spelling and its context, or nil when it is not a JSON
    ///   object with a spelling.
    internal static func match(of answer: String) -> GapMatch? {
        guard
            let object = try? JSONSerialization.jsonObject(with: Data(answer.utf8))
                as? [String: Any],
            let spelling = object[spellingField] as? String
        else {
            return nil
        }
        let context = object[contextField] as? String ?? ""
        return GapMatch(key: SpellingKeys.searchKey(spelling), context: context)
    }

    /// An answer line checked as `08` §1 says, with the kind its line needs (D-318).
    ///
    /// - Parameters:
    ///   - answer: The line.
    ///   - match: Its match.
    ///   - kinds: The kinds it may have.
    /// - Returns: The record, or nil when the answer is invalid.
    internal static func record(_ answer: String, match: GapMatch, kinds: Set<EntryKind>)
        -> Record?
    {
        guard let record = try? AnswerCheck.check(lines: [answer], query: match.key).first else {
            return nil
        }
        return kinds.contains(record.kind) ? record : nil
    }

    /// A record with every pronunciation marked not reviewed (`05` §3, D-323), and with its
    /// line's detail (D-403).
    ///
    /// - Parameters:
    ///   - record: The record.
    ///   - detail: The whole name its line gives, or no text.
    /// - Returns: The same record, not reviewed.
    internal static func unreviewed(_ record: Record, detail: String) -> Record {
        let pronunciations = record.pronunciations.map { pronunciation in
            RecordPronunciation(
                ipa: pronunciation.ipa,
                language: pronunciation.language,
                label: pronunciation.label,
                tags: pronunciation.tags,
                reviewed: false,
                written: pronunciation.written
            )
        }
        return
            (try? Record(
                spelling: record.spelling,
                kind: record.kind,
                pronunciations: pronunciations,
                context: record.context,
                detail: detail.isEmpty ? record.detail : detail,
                reference: record.reference
            )) ?? record
    }

    /// Whether a canary's answer is close: its first `en-US` pronunciation is close (P-EVAL-3)
    /// to one the canary accepts, both in General American form (D-319, D-323).
    ///
    /// - Parameters:
    ///   - record: The answer.
    ///   - canary: The canary.
    /// - Returns: True when it is close.
    internal static func isClose(_ record: Record, canary: Canary) -> Bool {
        guard let answer = record.pronunciations.lazy.compactMap(EvaluationItem.american).first
        else {
            return false
        }
        let accepted = canary.accepted.compactMap { text in
            (try? AmericanIPA(text, form: .keepingVowelsBeforeR)) ?? (try? AmericanIPA(text))
        }
        return !accepted.isEmpty && PronunciationScore(answer: answer, accepted: accepted).isClose
    }
}
