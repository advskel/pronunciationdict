/// The answers to one call's names, over the calls that ask what is still missing
/// (REQ-GEN-12, P-GEN-13).
internal struct DirectChunk: Sendable {
    /// The names, in the list's order.
    internal let questions: [DirectQuestion]

    /// The names among them whose sound is known.
    internal let hidden: [HiddenName]

    /// The accepted answers, by name.
    private var answers: [ExactText: ShortAnswer] = [:]

    /// The lines to ask next: every name, the hidden ones spread among them, that has no answer.
    internal var open: [DirectQuestion] {
        var lines = questions
        let step = max(1, questions.count / max(1, hidden.count))
        for (place, name) in hidden.enumerated() {
            lines.insert(name.question, at: min(lines.count, place * (step + 1)))
        }
        return lines.filter { answers[ExactText($0.name)] == nil }
    }

    /// How many hidden names have a close answer (P-EVAL-3).
    internal var closeHidden: Int {
        hidden.count { name in
            answers[ExactText(name.question.name)].map(name.isClose) ?? false
        }
    }

    /// Each hidden name with its answer and the accepted sounds, for a chunk put aside.
    internal var hiddenAnswers: [String] {
        hidden.map { name in
            let line = answers[ExactText(name.question.name)]?.line(for: name.question.name)
            return "\(line ?? "\(name.question.name): no valid answer"); "
                + "accepted: \(name.accepted.joined(separator: ", "))"
        }
    }

    /// The names it holds, by the first and the last.
    internal var span: String {
        "\(questions.first?.name ?? "") to \(questions.last?.name ?? "")"
    }

    /// The lines to keep, in the list's order, for the names that have an answer.
    internal var kept: [String] {
        questions.compactMap { answers[ExactText($0.name)]?.line(for: $0.name) }
    }

    /// The names without an answer.
    internal var unanswered: [DirectQuestion] {
        questions.filter { answers[ExactText($0.name)] == nil }
    }

    /// How many lines the model calls no name.
    internal var noNames: Int {
        questions.count { answers[ExactText($0.name)] == .noName }
    }

    /// Makes a chunk that nothing answers yet.
    ///
    /// - Parameters:
    ///   - questions: The names.
    ///   - hidden: The hidden names, none of them among the questions.
    internal init(questions: [DirectQuestion], hidden: [HiddenName]) {
        self.questions = questions
        self.hidden = hidden
    }

    /// Takes a call's answers: each to a name still open, answered once in the call.
    ///
    /// A model now and then writes its whole answer and then all of it again, put right: then the
    /// last answer to a name that passes the checks counts.
    ///
    /// - Parameter lines: The answer lines.
    internal mutating func take(_ lines: [String]) {
        let asked = Set(open.map { ExactText($0.name) })
        let first = Set(
            lines.prefix(asked.count).map(ShortAnswer.name(of:)).map(ExactText.init))
        let isWrittenAgain = lines.count > asked.count && first == asked
        let named = Dictionary(grouping: lines) { ExactText(ShortAnswer.name(of: $0)) }
        for (name, found) in named
        where asked.contains(name) && (found.count == 1 || isWrittenAgain) {
            let read = found.map { ShortAnswer.read($0, for: name.text) }
            if let answer = read.last(where: { $0 != .refused }) {
                answers[name] = answer
            }
        }
    }
}
