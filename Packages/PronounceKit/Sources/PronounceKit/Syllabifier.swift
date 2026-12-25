/// Splits a word into syllables by REQ-SYL-1 to -3; REQ-SYL-4 belongs to the respelling only
/// (D-77), and a word is never split across a space (REQ-SYL-5).
internal enum Syllabifier {
    /// The vowels that take a following ɹ into their nucleus (REQ-SYL-2).
    internal static let vowelsTakingR: Set<String> = ["ɑ", "ɔ", "ɛ", "ɪ", "ʊ"]

    /// The syllables of one word.
    ///
    /// - Parameter word: The word's phonemes in canonical form, with at least one vowel.
    /// - Returns: Its syllables, one for each vowel (REQ-SYL-1).
    internal static func syllables(of word: [IPASegment]) -> [Syllable] {
        let nuclei = nucleusRanges(of: word)
        var syllables: [Syllable] = nuclei.map { range in
            Syllable(
                onset: [],
                nucleus: word[range].map(\.symbol),
                coda: [],
                stress: word[range.lowerBound].stress
            )
        }
        guard let first = nuclei.first, let last = nuclei.last else {
            return []
        }
        // Consonants before the first nucleus open it; those after the last close it.
        syllables[0].onset = word[..<first.lowerBound].map(\.symbol)
        syllables[syllables.count - 1].coda = word[last.upperBound...].map(\.symbol)
        for position in nuclei.indices.dropFirst() {
            let run = Array(word[nuclei[position - 1].upperBound..<nuclei[position].lowerBound])
            let cluster = run.map(\.symbol)
            let vowel = word[nuclei[position].lowerBound].symbol
            var onsetLength = longestOnset(of: cluster, before: vowel)
            // D-492: a pair the rule lacks opens the syllable where its source marks it.
            if let mark = run.firstIndex(where: \.isMarked), run.count - mark > onsetLength,
                LegalOnsets.isLegalAtMark(Array(cluster[mark...]))
            {
                onsetLength = run.count - mark
                syllables[position].opensAtMark = true
            }
            syllables[position - 1].coda = Array(cluster.dropLast(onsetLength))
            syllables[position].onset = Array(cluster.suffix(onsetLength))
        }
        return syllables
    }

    /// Where each nucleus stands: a vowel, with the ɹ after it when REQ-SYL-2 joins them.
    ///
    /// - Parameter word: The word's phonemes.
    /// - Returns: The range of each nucleus, in order.
    private static func nucleusRanges(of word: [IPASegment]) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        var index = 0
        while index < word.count {
            guard word[index].isVowel else {
                index += 1
                continue
            }
            let next = word.dropFirst(index + 1).first
            let afterNext = word.dropFirst(index + 1).dropFirst().first
            let takesR =
                vowelsTakingR.contains(word[index].symbol) && next?.symbol == IPASymbols.rhotic
                && afterNext?.isStressedVowel != true
                && !LegalOnsets.opensAtMark(word, rhoticAt: index + 1)
            let end = index + (takesR ? IPASymbols.vowelAndRhotic : 1)
            ranges.append(index..<end)
            index = end
        }
        return ranges
    }

    /// The length of the longest run that ends a cluster and is a legal onset (REQ-SYL-3).
    ///
    /// - Parameters:
    ///   - cluster: The consonants between two nuclei.
    ///   - vowel: The vowel of the second nucleus.
    /// - Returns: How many consonants open the second syllable; 0 when none may.
    internal static func longestOnset(of cluster: [String], before vowel: String) -> Int {
        for length in stride(from: cluster.count, to: 0, by: -1)
        where LegalOnsets.isLegal(Array(cluster.suffix(length)), before: vowel) {
            return length
        }
        return 0
    }
}
