import PronounceKit

/// The judgment of one category chunk's answers (REQ-CAT-6, P-CAT-4).
internal struct CategoryCheck: Sendable {
    /// The lines asked, the hidden ones included.
    internal let asked: Int

    /// How many lines failed: not answered, answered twice, or answered wrongly in form; and
    /// one more for each answer to no line.
    internal let failures: Int

    /// The hidden lines.
    internal let hidden: Int

    /// The hidden lines whose answer has the kind they have.
    internal let right: Int

    /// What was accepted for spellings, hidden lines left out.
    internal let spellings: [SpellingCategories]

    /// What was accepted for topics, hidden lines left out.
    internal let topics: [TopicCategory]

    /// The lines that failed, hidden ones left out, as they are printed.
    internal let failed: [String]

    /// The hidden lines answered wrongly, as they are printed.
    internal let wrong: [String]

    /// Whether the chunk is accepted (P-CAT-4).
    internal var isAccepted: Bool {
        right >= PipelineConstants.categoryFewestRight
            && Double(failures) <= PipelineConstants.categoryLargestFailure * Double(asked)
    }

    /// Judges a chunk.
    ///
    /// - Parameters:
    ///   - lines: Its lines, the hidden ones among them.
    ///   - answers: The answers, nil for a line that is none.
    internal init(lines: [CategoryControl], answers: [CategoryAnswerLine?]) {
        var byNumber: [Int: [CategoryAnswerLine]] = [:]
        var strays = 0
        for answer in answers {
            if let answer, (1...max(lines.count, 1)).contains(answer.number) {
                byNumber[answer.number, default: []].append(answer)
            } else {
                strays += 1
            }
        }
        var failureCount = strays
        var rightCount = 0
        var keptSpellings: [SpellingCategories] = []
        var keptTopics: [TopicCategory] = []
        var failedLines: [String] = []
        var wrongLines: [String] = []
        for (index, line) in lines.enumerated() {
            let given = byNumber[index + 1] ?? []
            let shown = CategoryChunk.line(of: line.question, number: index + 1)
            let spelling = given.count == 1 ? Self.spelling(given[0], for: line.question) : nil
            let topic = given.count == 1 ? Self.topic(given[0], for: line.question) : nil
            let kinds = spelling?.meanings.map(\.kindCode) ?? topic.map { [$0.kindCode] }
            if kinds == nil {
                failureCount += 1
            }
            guard let expected = line.expected else {
                keptSpellings += spelling.map { [$0] } ?? []
                keptTopics += topic.map { [$0] } ?? []
                failedLines += kinds == nil ? [shown] : []
                continue
            }
            if line.isWord ? kinds?.first == expected : kinds?.contains(expected) == true {
                rightCount += 1
            } else {
                wrongLines.append(
                    "\(shown) => \(kinds?.joined(separator: ", ") ?? "none"), not \(expected)")
            }
        }
        asked = lines.count
        self.failures = failureCount
        hidden = lines.count { $0.expected != nil }
        self.right = rightCount
        self.spellings = keptSpellings
        self.topics = keptTopics
        self.failed = failedLines
        self.wrong = wrongLines
    }

    /// The accepted form of an answer for a spelling (REQ-CAT-2), or nil for one that breaks a
    /// rule.
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - question: What it answers.
    /// - Returns: The answer to keep.
    private static func spelling(_ answer: CategoryAnswerLine, for question: CategoryQuestion)
        -> SpellingCategories?
    {
        guard question.list == .spellings, let spelling = answer.spelling,
            SpellingKeys.sameIgnoringCase(spelling, question.spelling),
            (1...PipelineConstants.mostMeanings).contains(answer.meanings.count)
        else {
            return nil
        }
        let meanings = answer.meanings.compactMap { given in
            meaning(of: given, spelling: spelling, question: question)
        }
        guard meanings.count == answer.meanings.count else {
            return nil
        }
        // One meaning for each kind and series: of two places, the first, the better known.
        var seen: Set<[String]> = []
        let distinct = meanings.filter { seen.insert([$0.kindCode, $0.series ?? ""]).inserted }
        return SpellingCategories(key: question.key, spelling: spelling, meanings: distinct)
    }

    /// The accepted form of one meaning, or nil for one that breaks a rule.
    ///
    /// - Parameters:
    ///   - given: The meaning.
    ///   - spelling: The answer's spelling.
    ///   - question: What the answer answers.
    /// - Returns: The meaning to keep.
    private static func meaning(
        of given: CategoryAnswerLine.Meaning, spelling: String, question: CategoryQuestion
    ) -> CategoryMeaning? {
        let sound = (given.sound ?? 1) - 1
        guard let kind = EntryKind(code: given.kind), kind != .topic,
            question.sounds.indices.contains(sound),
            let series = series(given.series, kind: kind),
            given.spelling.map({ SpellingKeys.sameIgnoringCase($0, spelling) }) ?? true,
            isText(given.detail, longest: PipelineConstants.longestCategoryDetail)
        else {
            return nil
        }
        // D-406: nothing the AI writes describes a person; a word and a name need no
        // description.
        let isDescribed = kind != .person && kind != .word && kind != .name
        return CategoryMeaning(
            kind: kind,
            ipa: question.sounds[sound],
            detail: isDescribed ? given.detail : nil,
            series: series.isEmpty ? nil : series,
            spelling: given.spelling == spelling ? nil : given.spelling
        )
    }

    /// The accepted form of an answer for a topic (REQ-CAT-2), or nil for one that breaks a
    /// rule.
    ///
    /// - Parameters:
    ///   - answer: The answer.
    ///   - question: What it answers.
    /// - Returns: The answer to keep.
    private static func topic(_ answer: CategoryAnswerLine, for question: CategoryQuestion)
        -> TopicCategory?
    {
        guard question.list == .topicEntries, let kind = answer.kind.flatMap(EntryKind.init(code:)),
            kind != .topic, let series = series(answer.series, kind: kind),
            answer.spelling.map({ SpellingKeys.sameIgnoringCase($0, question.spelling) }) ?? true
        else {
            return nil
        }
        let isAsGiven = answer.spelling.map { ExactText($0) == ExactText(question.spelling) }
        return TopicCategory(
            spelling: question.spelling,
            context: question.context,
            kind: kind,
            series: series.isEmpty ? nil : series,
            written: isAsGiven == false ? answer.spelling : nil
        )
    }

    /// The series of a `fiction` answer, which needs one, or no text for another kind.
    ///
    /// - Parameters:
    ///   - series: The series given.
    ///   - kind: The answer's kind.
    /// - Returns: The series, or nil for a `fiction` answer without a valid one.
    private static func series(_ series: String?, kind: EntryKind) -> String? {
        guard kind == .fiction else {
            return ""
        }
        return series.flatMap { text in
            isText(text, longest: PipelineConstants.longestCategoryDetail) ? text : nil
        }
    }

    /// Whether a text may stand in an entry (REQ-REC-3) and is short enough.
    ///
    /// - Parameters:
    ///   - text: The text, or nil for none.
    ///   - longest: The most characters.
    /// - Returns: True when it is, or when there is none.
    private static func isText(_ text: String?, longest: Int) -> Bool {
        guard let text else {
            return true
        }
        return !text.isEmpty && text.count <= longest
            && text.first?.isWhitespace == false && text.last?.isWhitespace == false
            && !text.contains { $0.isNewline || $0 == "\t" }
    }
}
