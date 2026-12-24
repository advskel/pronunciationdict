import Foundation
import PronounceKit

/// The rules of an answer of `order` or `say` (REQ-REV-6, REQ-REV-7, REQ-REV-13), which turn a
/// subagent's numbers and letters into places and IPA.
internal struct SpellingRules {
    /// What the line asked.
    internal let question: OrderQuestion

    /// Checks the kind and the texts an answer gives (REQ-REV-6, P-CAT-5, D-406).
    ///
    /// - Parameters:
    ///   - kind: The kind's code.
    ///   - detail: The description, if any.
    ///   - series: The series, if any.
    /// - Throws: `ReviewAnswerError` for one that breaks a rule.
    private static func check(kind: String, detail: String?, series: String?)
        throws(ReviewAnswerError)
    {
        guard let known = EntryKind(code: kind), known != .topic else {
            throw ReviewAnswerError(reason: "no kind \(kind)")
        }
        guard detail == nil || known != .person else {
            throw ReviewAnswerError(reason: "a description of a person")
        }
        guard series == nil || known == .fiction else {
            throw ReviewAnswerError(reason: "a series of what is no fiction")
        }
        for text in [detail, series].compactMap(\.self)
        where !isText(text, longest: PipelineConstants.longestCategoryDetail) {
            throw ReviewAnswerError(reason: "a text that cannot stand in an entry")
        }
    }

    /// Whether a text may stand in an entry (REQ-REC-3) and in a line, and is short enough.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - longest: The most characters.
    /// - Returns: True when it may.
    private static func isText(_ text: String, longest: Int) -> Bool {
        let refused: Set<Unicode.GeneralCategory> = [
            .control, .format, .lineSeparator, .paragraphSeparator,
        ]
        return !text.isEmpty && text.count <= longest && !text.contains("|")
            && text.first?.isWhitespace == false && text.last?.isWhitespace == false
            && !text.unicodeScalars.contains { refused.contains($0.properties.generalCategory) }
    }

    /// An explainer without the quotation marks around it, which a reviewer wrote to quote the
    /// definition (REQ-REV-13).
    ///
    /// - Parameter text: The explainer.
    /// - Returns: The text; the same when the marks are part of it.
    internal static func unquoted(_ text: String) -> String {
        let marks: Set<Character> = ["\"", "\u{201C}", "\u{201D}"]
        guard let first = text.first, let last = text.last, marks.contains(first),
            marks.contains(last), text.dropFirst().dropLast().allSatisfy({ !marks.contains($0) })
        else {
            return text
        }
        let inner = String(text.dropFirst().dropLast())
        return inner.isEmpty ? text : inner
    }

    /// The American IPA an answer gives, read as every model's answer is (REQ-ANS-2, `03` §3.1).
    ///
    /// - Parameters:
    ///   - text: The IPA.
    ///   - ours: Our pronunciations, to which the nearest of the text's readings is taken; none for
    ///     the first reading.
    /// - Returns: The pronunciation.
    /// - Throws: `ReviewAnswerError` for IPA that cannot be read.
    internal static func american(_ text: String, near ours: [AmericanIPA])
        throws(ReviewAnswerError) -> AmericanIPA
    {
        guard let readings = try? GeneralIPAReader.readings(of: text), let first = readings.first
        else {
            throw ReviewAnswerError(reason: "IPA that is not valid: \(text)")
        }
        // The first of those as near, so none of ours leaves the first.
        return readings.min { one, other in
            PronunciationScore(answer: one, accepted: ours).distance
                < PronunciationScore(answer: other, accepted: ours).distance
        } ?? first
    }

    /// The answer as it is saved.
    ///
    /// - Parameter line: The subagent's answer.
    /// - Returns: The answer, without what is right already.
    /// - Throws: `ReviewAnswerError` for one that breaks a rule.
    internal func kept(_ line: SpellingAnswerLine) throws(ReviewAnswerError) -> SpellingAnswer {
        var kept = SpellingAnswer(
            key: SpellingKeys.searchKey(question.spelling), fingerprint: question.fingerprint)
        kept.order = try order(of: line)
        for (number, letter) in line.sounds {
            let place = try meaning(numbered: number).place
            kept.sounds[String(place)] = try sound(named: letter)
        }
        for fix in line.fixes {
            let own = try self.fix(fix)
            guard !kept.fixes.contains(where: { $0.meaning == own.meaning }) else {
                throw ReviewAnswerError(reason: "two fixes of one meaning")
            }
            kept.fixes += own.isEmpty ? [] : [own]
        }
        guard line.additions.count <= PipelineConstants.mostAdded else {
            throw ReviewAnswerError(reason: "too many meanings added")
        }
        for addition in line.additions {
            kept.additions.append(try self.addition(addition))
        }
        for letter in line.doubts {
            kept.doubts.append(try sound(named: letter))
        }
        kept.uses = try uses(of: line)
        return kept
    }

    /// The order an answer gives, as places; none for a line with one meaning, or when the
    /// reviewer cannot tell, which leaves today's.
    ///
    /// - Parameter line: The answer.
    /// - Returns: The places.
    /// - Throws: `ReviewAnswerError` for an order that is too long, names a meaning twice, or has a
    ///   number the line lacks.
    private func order(of line: SpellingAnswerLine) throws(ReviewAnswerError) -> [Int] {
        guard question.meanings.count > 1, !line.order.isEmpty else {
            return []
        }
        guard line.order.count <= PipelineConstants.mostOrdered,
            Set(line.order).count == line.order.count
        else {
            throw ReviewAnswerError(reason: "no order of at most three meanings")
        }
        var places: [Int] = []
        for number in line.order {
            places.append(try meaning(numbered: String(number)).place)
        }
        return places
    }

    /// The meaning a number names.
    ///
    /// - Parameter number: The number, in digits.
    /// - Returns: The meaning.
    /// - Throws: `ReviewAnswerError` when the line has none.
    private func meaning(numbered number: String) throws(ReviewAnswerError) -> ReviewMeaning {
        guard let index = Int(number), question.meanings.indices.contains(index - 1) else {
            throw ReviewAnswerError(reason: "no meaning \(number)")
        }
        return question.meanings[index - 1]
    }

    /// The IPA of the sound a letter names.
    ///
    /// - Parameter letter: The letter.
    /// - Returns: The IPA.
    /// - Throws: `ReviewAnswerError` when the line has none.
    private func sound(named letter: String) throws(ReviewAnswerError) -> String {
        guard let place = question.sound(named: letter) else {
            throw ReviewAnswerError(reason: "no sound \(letter)")
        }
        return question.sounds[place]
    }

    /// A fix without what is so already.
    ///
    /// - Parameter fix: The subagent's fix.
    /// - Returns: The fix, of the meaning's place.
    /// - Throws: `ReviewAnswerError` for one that breaks a rule.
    private func fix(_ fix: ReviewFix) throws(ReviewAnswerError) -> ReviewFix {
        let own = try meaning(numbered: String(fix.meaning))
        guard !fix.isGone else {
            var gone = ReviewFix(of: own.place)
            gone.isGone = true
            return gone
        }
        guard !fix.isEmpty else {
            throw ReviewAnswerError(reason: "a fix that says nothing")
        }
        let kind = fix.kind ?? own.kind
        try Self.check(kind: kind, detail: fix.detail, series: fix.series)
        let isNewFiction = kind == EntryKind.fiction.code && own.kind != kind
        guard !isNewFiction || fix.series != nil else {
            throw ReviewAnswerError(reason: "fiction without its series")
        }
        var kept = ReviewFix(of: own.place)
        kept.kind = kind == own.kind ? nil : kind
        kept.detail = fix.detail == own.detail ? nil : fix.detail
        kept.series = fix.series == own.context ? nil : fix.series
        return kept
    }

    /// An added meaning with its IPA in the stored form.
    ///
    /// - Parameter addition: The subagent's.
    /// - Returns: The meaning.
    /// - Throws: `ReviewAnswerError` for one that breaks a rule.
    private func addition(_ addition: ReviewAddition) throws(ReviewAnswerError) -> ReviewAddition {
        try Self.check(kind: addition.kind, detail: addition.detail, series: addition.series)
        let isFiction = addition.kind == EntryKind.fiction.code
        guard isFiction ? addition.series != nil : addition.detail != nil else {
            // A person's own description would be the AI's (D-406), so none is added.
            throw ReviewAnswerError(reason: "an added meaning that says nothing")
        }
        return ReviewAddition(
            kind: addition.kind,
            detail: addition.detail,
            series: addition.series,
            ipa: try Self.american(addition.ipa, near: []).text
        )
    }

    /// The explainers an answer gives, of uses without a description (REQ-REV-13).
    ///
    /// One of any other meaning is passed over, and a use may go without one: a "past tense" needs
    /// none.
    ///
    /// - Parameter line: The answer.
    /// - Returns: The explainers, by place.
    /// - Throws: `ReviewAnswerError` for one that breaks a rule.
    private func uses(of line: SpellingAnswerLine) throws(ReviewAnswerError) -> [String: String] {
        var uses: [String: String] = [:]
        for (number, text) in line.uses {
            let meaning = try meaning(numbered: number)
            // A description that the sources give stays.
            guard !meaning.sense.isEmpty, meaning.detail == nil else {
                continue
            }
            guard Self.isText(text, longest: PipelineConstants.longestExplainer),
                !text.contains(where: "()".contains), !uses.values.contains(text)
            else {
                throw ReviewAnswerError(reason: "an explainer that cannot stand on a card")
            }
            uses[String(meaning.place)] = text
        }
        return uses
    }
}
