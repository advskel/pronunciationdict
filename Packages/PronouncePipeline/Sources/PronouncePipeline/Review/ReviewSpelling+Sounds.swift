import PronounceKit

/// The pronunciations of a spelling that the first reviewer calls into doubt (REQ-REV-14,
/// REQ-REV-15).
extension ReviewSpelling {
    /// The doubtful pronunciations of a spelling, each in every meaning that has it.
    ///
    /// - Parameter answer: The accepted answer about these entries.
    /// - Returns: The pronunciations with the questions about them.
    internal func doubts(by answer: SpellingAnswer) -> [SoundDoubt] {
        var doubts: [SoundDoubt] = []
        for ipa in answer.doubts {
            guard let number = cards.sounds.firstIndex(of: ipa) else {
                continue
            }
            for index in cards.shown where cards.soundsOf[index].contains(number) {
                let own = cards.soundsOf[index].map { cards.sounds[$0] }
                doubts += doubt(
                    ipa, in: index, among: own.count > 1 ? own : cards.sounds, proposed: nil)
            }
        }
        if list == .say, let theirs = answer.ipa.flatMap({ try? AmericanIPA($0) }),
            let first = firstSound, let ours = first.americanIPA, let index = cards.shown.first,
            PronunciationScore(answer: theirs, accepted: [ours]).distance == .far
        {
            doubts += doubt(
                first.ipa, in: index, among: [first.ipa, theirs.text], proposed: theirs.text)
        }
        return doubts
    }

    /// The change to a pronunciation that the second reviewer writes, finding none of a line's
    /// right, which a third is asked about (REQ-REV-10).
    ///
    /// - Parameters:
    ///   - doubt: The doubtful pronunciation.
    ///   - own: The second reviewer's.
    /// - Returns: The change with its question, or nil for a meaning that no line lists.
    internal func proposal(for doubt: SoundDoubt, own: String) -> ProposedChange? {
        question.meaning(at: doubt.place).map { meaning in
            ProposedChange(
                change: .replacement(place: doubt.place, ipa: doubt.question.doubted, other: own),
                proposal: ReviewVersions(question: question, list: .sounds)
                    .pronunciation(meaning, today: doubt.question.doubted, proposed: own)
            )
        }
    }

    /// A doubtful pronunciation of one meaning.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - index: The meaning's entry, by its place among the group's entries.
    ///   - sounds: The pronunciations to choose among.
    ///   - proposed: The first reviewer's own, if it is far from ours.
    /// - Returns: The pronunciation with its question; none for a meaning that no line lists.
    private func doubt(_ ipa: String, in index: Int, among sounds: [String], proposed: String?)
        -> [SoundDoubt]
    {
        let entry = group.entries[index]
        let place = group.places[index]
        guard let meaning = question.meaning(at: place),
            let own = entry.pronunciations.first(where: { $0.isSound(ipa) })
        else {
            return []
        }
        let guided = sounds.filter { sound in
            let given = entry.pronunciations.filter { $0.isSound(sound) }.flatMap(\.sources)
            return !given.isEmpty && given.allSatisfy(PipelineConstants.guides.contains)
        }
        return [
            SoundDoubt(
                place: place,
                entry: entry,
                sources: own.sources,
                hasOthers: cards.soundsOf[index].count > 1,
                question: SoundQuestion(
                    spelling: question.spelling,
                    about: meaning.text(isMarked: true),
                    sounds: sounds,
                    guided: guided,
                    doubted: ipa,
                    proposed: proposed,
                    popularity: question.popularity,
                    basis: "\(group.fingerprint) \(place)"
                )
            )
        ]
    }
}
