import PronounceKit

/// What becomes of the pronunciations that the first reviewer calls into doubt (REQ-REV-15).
extension ReviewStep {
    /// Settles the doubtful pronunciations of a spelling: one is changed when two reviewers agree
    /// that it is wrong and on what is right, and is listed to be asked about when no second one
    /// was.
    ///
    /// - Parameters:
    ///   - doubts: The pronunciations, each in one meaning.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: The pronunciations with what became of each.
    internal func settled(
        _ doubts: [SoundDoubt], of spelling: ReviewSpelling, outcome: inout ReviewOutcome
    ) -> [SettledDoubt] {
        var settled: [SettledDoubt] = []
        for (_, own) in Dictionary(grouping: doubts, by: \.place).sorted(by: { $0.key < $1.key }) {
            var meaning: [SettledDoubt] = []
            for doubt in own {
                meaning.append(settle(doubt, of: spelling, outcome: &outcome))
            }
            settled += keepingOne(meaning, of: spelling, outcome: &outcome)
        }
        return settled
    }

    /// What becomes of one doubtful pronunciation.
    ///
    /// - Parameters:
    ///   - doubt: The pronunciation.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: What became of it, and the change to make, if any.
    private func settle(
        _ doubt: SoundDoubt, of spelling: ReviewSpelling, outcome: inout ReviewOutcome
    ) -> SettledDoubt {
        guard doubt.isAsked else {
            return SettledDoubt(doubt: doubt, fate: .notAsked)
        }
        guard let answer = inputs.sounds.answer(to: doubt.question) else {
            outcome.soundLines.append(SoundLine(question: doubt.question))
            return SettledDoubt(doubt: doubt, fate: .waiting)
        }
        var settled = SettledDoubt(doubt: doubt, fate: .unsettled, answer: answer)
        if let change = doubt.change(by: answer) {
            settled.fate = .changed
            settled.change = change
        } else if let pair = doubt.pair(by: answer) {
            settled.fate = .both
            settled.pair = pair
        } else if answer.right.contains(doubt.question.doubted) {
            settled.fate = .right
        } else if answer.right.isEmpty, let own = answer.own {
            write(own, for: &settled, of: spelling, outcome: &outcome)
        }
        return settled
    }

    /// Puts the second reviewer's own pronunciation in the place of a doubtful one when a third
    /// agrees, and lists it to be asked about when none was.
    ///
    /// - Parameters:
    ///   - own: The pronunciation.
    ///   - settled: The doubtful one, which it changes.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    private func write(
        _ own: String,
        for settled: inout SettledDoubt,
        of spelling: ReviewSpelling,
        outcome: inout ReviewOutcome
    ) {
        settled.fate = .unsettled
        settled.change = nil
        guard let proposed = spelling.proposal(for: settled.doubt, own: own) else {
            return
        }
        switch look(at: proposed, outcome: &outcome) {
        case .agreed:
            settled.fate = .changed
            settled.change = proposed.change

        case .notAsked:
            settled.fate = .waiting

        case .refused:
            break
        }
    }

    /// Keeps one sound of a meaning whose every sound two reviewers find wrong: the first, which
    /// gives way to the second reviewer's own when a third agrees with it.
    ///
    /// The second reviewer was asked about each sound alone, so the answers can also contradict
    /// each other, each calling right what the other calls wrong; then all of them stay.
    ///
    /// - Parameters:
    ///   - settled: The doubtful pronunciations of one meaning.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: The same, one of them kept or replaced.
    private func keepingOne(
        _ settled: [SettledDoubt], of spelling: ReviewSpelling, outcome: inout ReviewOutcome
    ) -> [SettledDoubt] {
        let isLeftOut = settled.allSatisfy { doubt in
            if case .removal = doubt.change { true } else { false }
        }
        guard isLeftOut, let every = settled.first?.doubt.sounds, settled.count >= every.count
        else {
            return settled
        }
        guard settled.allSatisfy({ $0.answer?.right.isEmpty == true }) else {
            return settled.map { each in
                SettledDoubt(doubt: each.doubt, fate: .unsettled, answer: each.answer)
            }
        }
        var kept = settled.sorted { $0.doubt.order < $1.doubt.order }
        let first = kept[0].doubt.question.doubted
        let written = kept.compactMap(\.answer?.own).first { text in
            guard let own = try? AmericanIPA(text), let ours = try? AmericanIPA(first) else {
                return false
            }
            return !own.isListed(as: ours)
        }
        if let written {
            write(written, for: &kept[0], of: spelling, outcome: &outcome)
        } else {
            kept[0].fate = .unsettled
            kept[0].change = nil
        }
        return kept
    }

    /// Makes changes, counts them, and lists what became of the doubtful pronunciations.
    ///
    /// - Parameters:
    ///   - changes: The changes two reviewers agree on, but for those of a pronunciation.
    ///   - doubts: The doubtful pronunciations with theirs.
    ///   - spelling: The spelling.
    ///   - outcome: What to count and list in.
    /// - Returns: The spelling with the changes.
    internal func make(
        _ changes: [ReviewChange],
        settling doubts: [SettledDoubt],
        in spelling: ReviewSpelling,
        outcome: inout ReviewOutcome
    ) -> ReviewApplication {
        var application = ReviewApplication(spelling, ordinaryWords: ordinaryWords)
        application.make(changes + doubts.compactMap(\.change))
        application.changeHidden(at: spelling.hidden)
        for change in application.made {
            outcome.counts.made[change.name, default: 0] += 1
        }
        outcome.counts.impossible += application.unmade.count
        outcome.pairs[spelling.group.key, default: []] += doubts.compactMap(\.pair)
        for settled in doubts {
            // One that could not be made changed nothing.
            let isUnmade = settled.change.map(application.unmade.contains) == true
            outcome.measure.list(settled.doubt, fate: isUnmade ? .unsettled : settled.fate)
        }
        return application
    }
}
