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
        var seen: Set<String> = []
        for ipa in answer.doubts where seen.insert(ipa).inserted {
            guard let number = cards.sounds.firstIndex(of: ipa) else {
                continue
            }
            for index in cards.shown where cards.soundsOf[index].contains(number) {
                let own = cards.soundsOf[index].map { cards.sounds[$0] }
                doubts += doubt(
                    ipa, in: index, among: own.count > 1 ? own : cards.sounds, proposed: nil)
            }
        }
        return doubts + (list == .say ? heard(by: answer) : [])
    }

    /// The doubt about the first sound of the spelling's first meaning, where a reviewer who was
    /// not shown it says another (REQ-REV-15): one far from ours; any other than ours where only
    /// CMUdict gives ours, whose names are as often wrong as right (D-456); where only Moby
    /// gives ours, one that says each word of the phrase as it is said alone (D-466); or for a name
    /// from around the world one that is two sounds from ours or stressed elsewhere (REQ-REV-17).
    ///
    /// - Parameter answer: The accepted answer to a line of `say` about that meaning.
    /// - Returns: The pronunciation with its question, or none.
    internal func heard(by answer: SpellingAnswer) -> [SoundDoubt] {
        guard let theirs = answer.ipa.flatMap({ try? AmericanIPA($0) }), let first = firstSound,
            let index = cards.shown.first
        else {
            return []
        }
        let own = cards.soundsOf[index].map { cards.sounds[$0] }
        let distance = PronunciationScore(
            answer: theirs, accepted: own.compactMap { try? AmericanIPA($0) }
        ).distance
        let isDoubtful = first.isGuessed || usualSounds.contains(where: theirs.hasSounds(of:))
        let isFarName = round.isNearest && distance == .twoOff
        guard distance == .far || isFarName || (isDoubtful && distance != .same) else {
            return []
        }
        // Ours comes first, in the text its entry has.
        let ours = [first.ipa] + own.filter { !first.isSound($0) }
        return doubt(first.ipa, in: index, among: ours + [theirs.text], proposed: theirs.text)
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
    ///   - proposed: The first reviewer's own, if it was given without having seen ours.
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
                sounds: cards.soundsOf[index].map { cards.sounds[$0] },
                question: SoundQuestion(
                    spelling: question.spelling,
                    about: meaning.text(isMarked: true),
                    sounds: sounds,
                    guided: guided,
                    doubted: ipa,
                    proposed: proposed,
                    popularity: question.popularity,
                    basis: "\(question.fingerprint) \(place)"
                )
            )
        ]
    }
}
