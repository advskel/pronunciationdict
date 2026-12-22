import PronounceKit

/// A line of a waiting review chunk, or of `data/out/sense-controls.jsonl`: a word really asked
/// about, or a hidden one whose answer is certain (REQ-REV-2).
internal struct SenseControl: Codable, Hashable, Sendable {
    /// One meaning of a hidden word, from the evaluation set.
    internal struct Meaning: Codable, Hashable, Sendable {
        /// The numbers of the sounds it has, from 1.
        internal let sounds: [Int]

        /// The codes of its parts of speech; none when the evaluation set tells it only in words.
        internal let parts: [String]
    }

    /// The question, which says nothing of the answer.
    internal let question: SenseQuestion

    /// Whether the line is a hidden one.
    internal let isHidden: Bool

    /// What a right answer of a hidden line keeps apart: two meanings or more, or none for a word
    /// whose sounds are variants.
    internal let expected: [Meaning]

    /// The hidden line of a word of the evaluation set: its sounds by meaning.
    ///
    /// - Parameters:
    ///   - question: The question.
    ///   - item: The word's item.
    /// - Returns: The line, or nil when the dictionary does not have two of its meanings' sounds.
    internal static func split(_ question: SenseQuestion, by item: EvaluationItem) -> Self? {
        var meanings: [Meaning] = []
        let tagged = item.record.pronunciations.filter { !$0.tags.isEmpty }
        for tags in tagged.map(\.tags).reduce(
            into: [[PronunciationTag]](),
            { known, tags in
                known += known.contains(tags) ? [] : [tags]
            })
        {
            let forms = tagged.filter { $0.tags == tags }.compactMap(EvaluationItem.american)
            let numbers = question.sounds.indices.filter { index in
                guard question.sounds[index].lang == nil,
                    let sound = try? AmericanIPA(question.sounds[index].ipa)
                else {
                    return false
                }
                return forms.contains { $0.isSameSound(as: sound) }
            }
            if !numbers.isEmpty {
                meanings.append(
                    Meaning(
                        sounds: numbers.map { $0 + 1 },
                        parts: tags.filter(\.isInSense).map(\.code)))
            }
        }
        let all = meanings.flatMap(\.sounds)
        return meanings.count > 1 && Set(all).count == all.count
            ? Self(question: question, isHidden: true, expected: meanings) : nil
    }

    /// Whether an accepted answer is right (REQ-REV-3).
    ///
    /// - Parameter groups: The answer's groups.
    /// - Returns: True when it is; true for a line that is really asked.
    internal func isRight(_ groups: [SenseGroupLine]) -> Bool {
        guard isHidden else {
            return true
        }
        guard !expected.isEmpty else {
            return groups.isEmpty
        }
        let isApart = groups.allSatisfy { group in
            // At most one of the meanings has a sound in it.
            expected.count { !Set($0.sounds).isDisjoint(with: group.sounds) } <= 1
        }
        return !groups.isEmpty && isApart
            && expected.allSatisfy { meaning in
                meaning.parts.isEmpty
                    || groups.contains { group in
                        !Set(meaning.sounds).isDisjoint(with: group.sounds)
                            && !Set(meaning.parts).isDisjoint(with: group.parts)
                    }
            }
    }
}
