/// The slips that fingers and spellers make most in a word, its first letter right (D-494).
///
/// They are two letters that change places, one left out, one doubled, a neighbor on the keyboard,
/// and another vowel.
internal enum LetterSlips {
    /// The keys around each key of the keyboard.
    private static let neighbors: [UInt8: [UInt8]] = Dictionary(
        uniqueKeysWithValues: """
            qwa wqeas ewrsd retdf tryfg ytugh uyihj iuojk oipkl pol aqwsz sweadzx dersfxc frtdgcv \
            gtyfhvb hyugjbn juikhnm kiojlm lopk zasx xzcsd cxvdf vcbfg bvngh nbmhj mnjk
            """
            .split(separator: " ")
            .map { row in (Array(row.utf8)[0], Array(row.utf8.dropFirst())) })

    /// The vowels.
    private static let vowels = Array("aeiou".utf8)

    /// The slips of a word.
    ///
    /// - Parameter key: The word's search key.
    /// - Returns: What each slip makes of it.
    internal static func of(_ key: String) -> Set<String> {
        let word = Array(key.utf8)
        var slips: Set<[UInt8]> = []
        for place in word.indices {
            let (before, after) = (word[..<place], word[(place + 1)...])
            slips.insert(before + [word[place], word[place]] + after)
            if let next = after.first {
                slips.insert(before + [next, word[place]] + after.dropFirst())
            }
            guard place > 0 else {
                continue
            }
            slips.insert(Array(before + after))
            let others = vowels.contains(word[place]) ? vowels : []
            for letter in (neighbors[word[place]] ?? []) + others {
                slips.insert(before + [letter] + after)
            }
        }
        slips.remove(word)
        return Set(slips.compactMap { String(bytes: $0, encoding: .utf8) })
    }
}
