/// Joins t and ʃ into tʃ, and d and ʒ into dʒ, where a source writes the affricate as two
/// symbols (D-190, `03` §3.4, §3.5).
///
/// Moby writes the sound of "ch" as `t/S/` in most of its lines (*charlie*, *belcher*), and
/// Wikipedia's template can give `t` and `ʃ` as two parameters (*bitch*). They stay two
/// phonemes only when the spelling has them as two sounds: t before sh (*courtship*,
/// *nutshell*), or d before zh, s, or g. Only two phonemes side by side in one word, with no
/// stress mark between them, are joined.
internal enum Affricates {
    /// The phonemes made by joining two (D-190): each is its two parts written together.
    private static let joinedPhonemes: Set<String> = ["tʃ", "dʒ"]

    /// The letters of a spelling, after a phoneme's first letter, that keep the pair apart
    /// (D-190): t before sh; d before zh, s, or g.
    private static let separateSpellings: [String: [String]] = [
        "t": ["tsh"], "d": ["dzh", "ds", "dg"],
    ]

    /// The characters a spelling is split into words at: spaces and Moby's word separator.
    private static let wordSeparators: Set<Character> = ["_"]

    /// Joins the pairs of D-190 in a reader's tokens, unless the spelling keeps them apart.
    ///
    /// - Parameters:
    ///   - words: The tokens of each word.
    ///   - spelling: The spelling the pronunciation is for.
    /// - Returns: The tokens of each word, with each pair the spelling does not keep apart
    ///   joined.
    internal static func joined(_ words: [[IPAToken]], spelling: String) -> [[IPAToken]] {
        let kept = keptApart(by: spelling)
        return words.map { word in
            var result: [IPAToken] = []
            for token in word {
                if case .phoneme(let second) = token, case .phoneme(let first) = result.last,
                    joinedPhonemes.contains(first + second), !kept.contains(first)
                {
                    result[result.count - 1] = .phoneme(first + second)
                } else {
                    result.append(token)
                }
            }
            return result
        }
    }

    /// The first phonemes of the pairs a spelling keeps apart (D-190).
    ///
    /// Each word of the spelling is read in small letters, letters only, so *nut-shell* has t
    /// before sh.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: "t" when a word spells t before sh, and "d" when one spells d before zh, s, or
    ///   g.
    private static func keptApart(by spelling: String) -> Set<String> {
        let words = spelling.lowercased()
            .split { $0.isWhitespace || wordSeparators.contains($0) }
            .map { word in String(word.filter(\.isLetter)) }
        return Set(
            separateSpellings.compactMap { phoneme, spellings in
                let isKept = words.contains { word in
                    spellings.contains { word.contains($0) }
                }
                return isKept ? phoneme : nil
            })
    }
}
