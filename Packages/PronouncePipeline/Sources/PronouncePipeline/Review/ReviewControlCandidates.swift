import PronounceKit

/// Finds the spellings whose answer is certain, and makes the hidden lines of `order`, `say`,
/// `looks`, and `sounds` from them (REQ-REV-11).
internal struct ReviewControlCandidates {
    /// The words of a description that says which part of the United States a place is in, though
    /// it names no state.
    private static let americanWords: Set<String> = ["American", "U.S.", "United", "US", "USA"]

    /// What a description that names where a place is has in it.
    private static let placeWord = " in "

    /// What a description has in it that only says that several things have the name.
    private static let emptyWords = ["same name", "same term", "ndex of articles", "isambiguation"]

    /// What makes an answer certain.
    private let facts: ReviewFacts

    /// The evaluation set's words that are said one way for one use and another way for another.
    private let items: [ExactText: EvaluationItem]

    /// Descriptions of places outside the United States, to plant on places in it.
    private let foreignDetails: [String]

    /// The hidden lines found, by their sort.
    private var orderLines: [HiddenSort: [OrderLine]] = [:]

    /// The hidden lines of `say` found, by their sort.
    private var sayLines: [HiddenSort: [SayLine]] = [:]

    /// The hidden lines of `looks` found, by their sort.
    private var lookLines: [HiddenSort: [LookLine]] = [:]

    /// The hidden lines of `sounds` found, by their sort.
    private var soundLines: [HiddenSort: [SoundLine]] = [:]

    /// What makes the hidden lines of `sounds`.
    private let soundControls: SoundControls

    /// Begins with no line.
    ///
    /// - Parameters:
    ///   - facts: What makes an answer certain.
    ///   - entries: Every entry, for the descriptions to plant.
    internal init(facts: ReviewFacts, entries: [Entry]) {
        self.facts = facts
        let split = facts.evaluation.filter { $0.category == .sameSpelling }
        items = Dictionary(split.map { (ExactText($0.record.spelling), $0) }) { first, _ in first }
        let states = Set(PipelineConstants.postalAbbreviations.keys)
        var details: Set<String> = []
        for entry in entries
        where entry.kind == .place && !entry.context.isEmpty && !entry.isDetailFromAI
            && EntryKey.placeAlias(of: entry.context) == nil
        {
            let words = entry.detail?.split(separator: " ").map(String.init) ?? []
            if let detail = entry.detail, detail.contains(Self.placeWord),
                detail.count <= PipelineConstants.longestCategoryDetail,
                Self.americanWords.isDisjoint(with: words), !states.contains(where: detail.contains)
            {
                details.insert(detail)
            }
        }
        foreignDetails = details.sorted { $0.precedesInCodePoints($1) }
        soundControls = SoundControls(entries: entries)
    }

    /// Chooses lines by a seed.
    ///
    /// - Parameter pools: The lines found, by their sort.
    /// - Returns: The lines chosen.
    private static func picked<Line: ReviewLine>(_ pools: [HiddenSort: [Line]]) -> [Line] {
        let precedes = { (one: Line, other: Line) in
            one.subject == other.subject
                ? one.fingerprint < other.fingerprint
                : one.subject.precedesInCodePoints(other.subject)
        }
        let ordered = pools.sorted { $0.key.rawValue < $1.key.rawValue }
        return ordered.flatMap { sort, lines in
            var seed = ChunkSeed(text: "hidden \(sort.rawValue)")
            let shuffled = lines.sorted(by: precedes).shuffled(using: &seed)
            return shuffled.prefix(PipelineConstants.hiddenPool).sorted(by: precedes)
        }
    }

    /// Whether a meaning's full name and description tell what it is.
    ///
    /// - Parameter meaning: The meaning.
    /// - Returns: False without either, with a description that is the AI's, and with one that says
    ///   only where it is or that several things have the name.
    private static func isTold(_ meaning: ReviewMeaning) -> Bool {
        guard let detail = meaning.detail, !meaning.context.isEmpty else {
            return false
        }
        // A lone name, such as VOA's "Pakistan", says where and not what.
        let isPhrase = detail.split(separator: " ").contains { $0.first?.isLowercase == true }
        return isPhrase && !meaning.isDetailFromAI
            && !emptyWords.contains { detail.contains($0) }
    }

    /// Whether a spelling is well known enough for a reviewer to be certain of it.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True when it is.
    private static func isKnown(_ spelling: ReviewSpelling) -> Bool {
        spelling.question.popularity >= PipelineConstants.reviewPopularFrom
    }

    /// The lines, at most `hiddenPool` of a sort, chosen by a seed.
    ///
    /// - Returns: The lines, each list's in code-point order of their spellings.
    internal func picked() -> ReviewControls {
        ReviewControls(
            orderLines: Self.picked(orderLines),
            sayLines: Self.picked(sayLines),
            lookLines: Self.picked(lookLines),
            soundLines: Self.picked(soundLines)
        )
    }

    /// Makes what hidden lines a spelling gives.
    ///
    /// - Parameter spelling: The spelling.
    internal mutating func consider(_ spelling: ReviewSpelling) {
        plant(in: spelling)
        settle(spelling)
        if Self.isKnown(spelling), let line = soundControls.line(for: spelling) {
            soundLines[line.sort ?? .planted, default: []].append(line)
        }
        guard spelling.list == .order else {
            return
        }
        order(spelling)
        swap(spelling)
    }

    /// Hides a line in its list.
    ///
    /// - Parameters:
    ///   - question: What the line tells.
    ///   - expected: What a right answer says.
    ///   - list: The list.
    private mutating func hide(
        _ question: OrderQuestion, expecting expected: HiddenAnswer, in list: ReviewList
    ) {
        if list == .order {
            orderLines[expected.sort, default: []].append(
                OrderLine(question: question, expected: expected))
        } else {
            sayLines[expected.sort, default: []].append(
                SayLine(question: question, expected: expected))
        }
    }

    /// Plants a kind that a meaning surely is not, and on a place in the United States the
    /// description of a place abroad.
    ///
    /// The meaning is one whose full name and sourced description tell what it is, however few know
    /// it; or an ordinary word.
    ///
    /// - Parameter spelling: The spelling.
    private mutating func plant(in spelling: ReviewSpelling) {
        let question = spelling.question
        var seed = ChunkSeed(text: "planted \(question.fingerprint)")
        let told = question.meanings.indices.filter { Self.isTold(question.meanings[$0]) }
        let words = isOrdinaryWord(spelling) ? [0] : []
        guard let number = (told + words).randomElement(using: &seed) else {
            return
        }
        let meaning = question.meanings[number]
        let kinds = EntryKind(code: meaning.kind).flatMap { PipelineConstants.plantedKinds[$0] }
        if let wrong = kinds?.randomElement(using: &seed) {
            var planted = question
            planted.meanings[number].kind = wrong.code
            var right = ReviewFix(of: meaning.place)
            right.kind = meaning.kind
            add(planted, sort: .kind, fix: right, of: spelling)
        }
        if told.contains(number), EntryKey.placeAlias(of: meaning.context) != nil,
            let wrong = foreignDetails.randomElement(using: &seed)
        {
            var planted = question
            planted.meanings[number].detail = wrong
            var right = ReviewFix(of: meaning.place)
            right.detail = meaning.detail
            add(planted, sort: .detail, fix: right, of: spelling)
        }
    }

    /// Whether a spelling is a well-known word in small letters and nothing else.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True when it is.
    private func isOrdinaryWord(_ spelling: ReviewSpelling) -> Bool {
        guard spelling.cards.shown.count == 1, let first = spelling.firstSound else {
            return false
        }
        let entry = spelling.group.entries[spelling.cards.shown[0]]
        return entry.kind == .word && entry.isPlain && !SpellingForm.hasCapital(entry.spelling)
            && Self.isKnown(spelling) && first.isSettled
    }

    /// Adds a planted mistake to its list and to `looks`.
    ///
    /// - Parameters:
    ///   - planted: What the line tells, the mistake included.
    ///   - sort: The sort of the mistake.
    ///   - fix: What puts it right.
    ///   - spelling: The spelling.
    private mutating func add(
        _ planted: OrderQuestion, sort: HiddenSort, fix: ReviewFix, of spelling: ReviewSpelling
    ) {
        hide(planted, expecting: HiddenAnswer(sort: sort, flagged: fix.meaning), in: spelling.list)
        guard let meaning = planted.meaning(at: fix.meaning) else {
            return
        }
        let versions = ReviewVersions(question: planted, list: spelling.list)
        look(versions.fix(fix, of: meaning, isOneOfSeveral: false), sort: sort)
    }

    /// Adds a hidden line of `looks`.
    ///
    /// - Parameters:
    ///   - proposal: The change, whose proposed version is the true one.
    ///   - sort: The sort of the line.
    private mutating func look(_ proposal: ReviewProposal, sort: HiddenSort) {
        lookLines[sort, default: []].append(LookLine(proposal: proposal, sort: sort))
    }

    /// Takes a spelling with one meaning whose first sound several source families give: nothing is
    /// wrong with it.
    ///
    /// - Parameter spelling: The spelling.
    private mutating func settle(_ spelling: ReviewSpelling) {
        guard spelling.cards.shown.count == 1, let first = spelling.firstSound,
            let text = spelling.cards.sounds.first, Self.isKnown(spelling), first.isSettled
        else {
            return
        }
        hide(
            spelling.question,
            expecting: HiddenAnswer(sort: .settled, settled: text),
            in: spelling.list)
    }

    /// Takes a spelling whose first meaning is certain: an everyday word beside only what is rare,
    /// or a large city beside only small places.
    ///
    /// - Parameter spelling: The spelling.
    private mutating func order(_ spelling: ReviewSpelling) {
        let shown = spelling.cards.shown.prefix(PipelineConstants.reviewMeanings)
        let entries = shown.map { spelling.group.entries[$0] }
        guard entries.count > 1, spelling.group.key.count >= PipelineConstants.shortestInnerWord,
            let index = facts.certainFirst(of: entries)
        else {
            return
        }
        let places = shown.map { spelling.group.places[$0] }
        hide(
            spelling.question,
            expecting: HiddenAnswer(sort: .order, first: places[index]),
            in: .order)
        guard let other = places.indices.first(where: { $0 != index }) else {
            return
        }
        let versions = ReviewVersions(question: spelling.question, list: .order)
        look(
            versions.order(
                today: [places[other], places[index]], proposed: [places[index], places[other]]),
            sort: .order)
    }

    /// Gives two uses of a word of the evaluation set each other's sound.
    ///
    /// - Parameter spelling: The spelling.
    private mutating func swap(_ spelling: ReviewSpelling) {
        let question = spelling.question
        let uses = usesBySound(of: spelling)
        guard uses.count == 1 + 1,
            Set(question.meanings[uses[0]].sounds).isDisjoint(
                with: question.meanings[uses[1]].sounds)
        else {
            return
        }
        var planted = question
        planted.meanings[uses[0]].sounds = question.meanings[uses[1]].sounds
        planted.meanings[uses[1]].sounds = question.meanings[uses[0]].sounds
        var own: [String: [String]] = [:]
        for use in uses {
            let meaning = question.meanings[use]
            own[String(meaning.place)] = meaning.sounds.map { question.sounds[$0] }
        }
        hide(planted, expecting: HiddenAnswer(sort: .swapped, sounds: own), in: .order)
        let meaning = planted.meanings[uses[0]]
        let versions = ReviewVersions(question: planted, list: .order)
        if let wrong = meaning.sounds.first, let right = question.meanings[uses[0]].sounds.first {
            look(
                versions.sound(
                    meaning, today: question.sounds[wrong], proposed: question.sounds[right]),
                sort: .swapped)
        }
    }

    /// The numbers, from 0, of a word's uses to which the evaluation set gives a sound, each with
    /// that sound first.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The numbers, one for each meaning of the set's item; none for a word it lacks.
    private func usesBySound(of spelling: ReviewSpelling) -> [Int] {
        let entries = spelling.group.entries
        guard let word = entries.first(where: { !$0.sense.isEmpty }),
            let item = items[ExactText(word.spelling)]
        else {
            return []
        }
        var tags: [[PronunciationTag]] = []
        for pronunciation in item.record.pronunciations
        where !pronunciation.tags.isEmpty && !tags.contains(pronunciation.tags) {
            tags.append(pronunciation.tags)
        }
        let numbers = tags.compactMap { own -> Int? in
            let forms = item.record.pronunciations.filter { $0.tags == own }
                .compactMap(EvaluationItem.american)
            return entries.indices.first { index in
                let first = entries[index].pronunciations.lazy.compactMap(\.americanIPA).first
                return !Set(entries[index].sense).isDisjoint(with: own)
                    && first.map { first in forms.contains { $0.isSameSound(as: first) } } == true
            }
            .map { spelling.question.number(of: spelling.group.places[$0]) - 1 }
        }
        return Set(numbers).count == tags.count && !numbers.contains(-1) ? numbers : []
    }
}
