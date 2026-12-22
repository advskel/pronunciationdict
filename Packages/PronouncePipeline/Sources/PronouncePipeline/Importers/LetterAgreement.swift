import PronounceKit

/// How well a word's letters agree with a pronunciation's sounds (`05` table 3.4, REQ-IMP-4,
/// D-408): of *Lake Ladoga*, /ˈlædəɡə/ is *Ladoga*, though *Lake* could begin and end it too.
internal enum LetterAgreement {
    /// The phonemes that are counted: every consonant but j, which letters seldom show, and the
    /// two vowels that hold an r.
    private static let counted = PipelineConstants.consonantsOfLetters.values
        .reduce(into: Set<String>()) { $0.formUnion($1) }

    /// The share of the consonants that letters and sounds have in common, in order: twice their
    /// number, divided by the letters' and the sounds' together.
    ///
    /// - Parameters:
    ///   - text: The word.
    ///   - phonemes: The pronunciation's phonemes.
    /// - Returns: The share, from 0 to 1; 1 when neither has a consonant.
    internal static func share(of text: String, with phonemes: [String]) -> Double {
        let letters = consonantLetters(of: text)
        let sounds = phonemes.filter(counted.contains)
        guard !letters.isEmpty || !sounds.isEmpty else {
            return 1
        }
        let common = longestCommon(letters, sounds)
        return Double(common + common) / Double(letters.count + sounds.count)
    }

    /// The consonant letters that may spell a sound, folded: doubled ones once, no w after the
    /// first letter, and an h only before a vowel letter and not after a letter it changes.
    ///
    /// - Parameter text: The word.
    /// - Returns: The letters, in order.
    private static func consonantLetters(of text: String) -> [Character] {
        let folded = Array(SpellingKeys.searchKey(text).filter(\.isLetter))
        return folded.indices.compactMap { index in
            let letter = folded[index]
            let last = index > 0 ? folded[index - 1] : nil
            let next = index + 1 < folded.count ? folded[index + 1] : nil
            guard PipelineConstants.consonantsOfLetters[letter] != nil, letter != last else {
                return nil
            }
            switch letter {
            case "h":
                let isSounded =
                    next.map(PipelineConstants.vowelLetters.contains) == true
                    && last.map(PipelineConstants.lettersBeforeSilentH.contains) != true
                return isSounded ? letter : nil

            case "w":
                return last == nil ? letter : nil

            default:
                return letter
            }
        }
    }

    /// How many letters and sounds pair up in order.
    ///
    /// - Parameters:
    ///   - letters: The letters.
    ///   - sounds: The sounds.
    /// - Returns: The length of their longest common subsequence.
    private static func longestCommon(_ letters: [Character], _ sounds: [String]) -> Int {
        var row = [Int](repeating: 0, count: sounds.count + 1)
        for letter in letters {
            let spelled = PipelineConstants.consonantsOfLetters[letter] ?? []
            var diagonal = 0
            for (index, sound) in sounds.enumerated() {
                let above = row[index + 1]
                row[index + 1] =
                    spelled.contains(sound) ? diagonal + 1 : max(above, row[index])
                diagonal = above
            }
        }
        return row.last ?? 0
    }
}
