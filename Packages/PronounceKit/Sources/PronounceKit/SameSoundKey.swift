/// What two American pronunciations must share to count as the same in the merge and when the
/// models' answers are combined (REQ-MRG-2, REQ-FB-6, D-27, D-112, D-215).
///
/// Two forms count as the same when their phonemes are equal in order, across word spaces,
/// with every ɪ in a syllable without primary stress read as ə, and when the syllables with
/// primary stress of one are among those of the other. So they may differ in secondary stress
/// (D-27, D-112), in word spaces (*tag team* ˈtæɡ ˌtim and ˈtæɡˌtim), and in primary stresses
/// where the other form has a secondary or none (*teleport* ˈtɛləˌpɔɹt and ˈtɛləˈpɔɹt; *CIA*
/// ˈsiˈaɪˈeɪ and ˌsiˌaɪˈeɪ) (D-215); a stress moved from one syllable to another keeps them
/// apart (*extract* ˈɛkˌstɹækt and ɛkˈstɹækt).
///
/// That test, `AmericanIPA.isSameSound(as:)`, is not transitive: ˈtɛləpɔɹt and tɛləˈpɔɹt are
/// each the same as ˈtɛləˈpɔɹt, but not as each other. The merge needs an equivalence, so it
/// takes the keys of `keys(of:)`: among one entry's pronunciations, the forms the test links,
/// directly or through others, share one key. The key of a form alone, `init(_:)`, is equal
/// only for forms that the test finds the same with the same primary stresses.
///
/// The only syllable of a one-word, one-syllable pronunciation counts as unstressed. A key is
/// built from phonemes, not from text, so a dot or a removed mark never joins two phonemes into
/// one.
public struct SameSoundKey: Sendable, Hashable {
    /// The phonemes in order, across the words, each ɪ without primary stress read as ə.
    private let phonemes: [String]

    /// The positions of the syllables with primary stress, counted across the words.
    private let primaries: [Int]

    /// Makes the key of a pronunciation taken alone.
    ///
    /// - Parameter ipa: The pronunciation.
    public init(_ ipa: AmericanIPA) {
        self.init(ipa, joinsRColoredVowels: false)
    }

    /// Makes the key of a pronunciation taken alone, as the merge or as a card reads it.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - joinsRColoredVowels: Whether ɝ is read as ɚ, as a card reads it (REQ-UI-9).
    private init(_ ipa: AmericanIPA, joinsRColoredVowels: Bool) {
        let syllables = Array(ipa.words.joined())
        phonemes = syllables.flatMap { syllable in
            // D-27, D-112: an ɪ without primary stress reads as ə, secondary stress being
            // removed first. The lone syllable of a one-word pronunciation has no mark
            // (REQ-IPA-5), so it is unstressed here without a rule of its own.
            let isStressed = syllable.stress == .primary
            return syllable.phonemes.map { phoneme in
                if joinsRColoredVowels, phoneme == IPASymbols.rColoredVowel {
                    return IPASymbols.rColoredSchwa
                }
                return !isStressed && phoneme == IPASymbols.reducibleVowel
                    ? IPASymbols.schwa : phoneme
            }
        }
        primaries = syllables.indices.filter { syllables[$0].stress == .primary }
    }

    /// The keys of a set of pronunciations, such as one entry's: forms linked by
    /// `AmericanIPA.isSameSound(as:)`, directly or through other forms of the set, share one
    /// key, and forms not linked do not (D-215).
    ///
    /// The shared key is that of the class's first form in code-point order of its text, so the
    /// keys do not depend on the order the forms come in.
    ///
    /// - Parameter forms: The pronunciations.
    /// - Returns: The key of each pronunciation.
    public static func keys(of forms: some Sequence<AmericanIPA>) -> [AmericanIPA: Self] {
        keys(of: forms, joinsRColoredVowels: false)
    }

    /// The keys that put pronunciations on the cards of a result (REQ-UI-9, D-396): those of
    /// `keys(of:)`, with ɝ read as ɚ, which sources write for one another in a syllable without
    /// stress (*Berlin* bɝˈlɪn and bɚˈlɪn) and which are respelled alike.
    ///
    /// - Parameter forms: The pronunciations of the entries that share a spelling.
    /// - Returns: The key of each pronunciation.
    public static func cardKeys(of forms: some Sequence<AmericanIPA>) -> [AmericanIPA: Self] {
        keys(of: forms, joinsRColoredVowels: true)
    }

    /// The keys of a set of pronunciations, as the merge or as a card reads them.
    ///
    /// - Parameters:
    ///   - forms: The pronunciations.
    ///   - joinsRColoredVowels: Whether ɝ is read as ɚ.
    /// - Returns: The key of each pronunciation.
    private static func keys(
        of forms: some Sequence<AmericanIPA>, joinsRColoredVowels: Bool
    ) -> [AmericanIPA: Self] {
        let distinct = Array(Set(forms)).sorted { lhs, rhs in
            lhs.text.unicodeScalars.lexicographicallyPrecedes(rhs.text.unicodeScalars)
        }
        let keys = distinct.map { Self($0, joinsRColoredVowels: joinsRColoredVowels) }
        // Each form's class, as the index of the class's first form (`distinct` is sorted).
        var classes = Array(distinct.indices)
        for index in distinct.indices {
            for other in 0..<index where keys[other].isSame(as: keys[index]) {
                let (low, high) = ordered(
                    root(of: other, in: classes), root(of: index, in: classes))
                classes[high] = low
            }
        }
        var result: [AmericanIPA: Self] = [:]
        for index in distinct.indices {
            result[distinct[index]] = keys[root(of: index, in: classes)]
        }
        return result
    }

    /// The first form of a form's class.
    ///
    /// - Parameters:
    ///   - index: The form.
    ///   - classes: Each form's link toward its class's first form.
    /// - Returns: The class's first form.
    private static func root(of index: Int, in classes: [Int]) -> Int {
        var current = index
        while classes[current] != current {
            current = classes[current]
        }
        return current
    }

    /// Two numbers, the smaller first.
    ///
    /// - Parameters:
    ///   - first: One number.
    ///   - second: Another.
    /// - Returns: Both, in order.
    private static func ordered(_ first: Int, _ second: Int) -> (Int, Int) {
        first < second ? (first, second) : (second, first)
    }

    /// Whether two forms count as the same (D-215): the same phonemes, and the primary stresses
    /// of one among those of the other.
    ///
    /// - Parameter other: The other form's key.
    /// - Returns: True when they count as the same.
    internal func isSame(as other: Self) -> Bool {
        guard phonemes == other.phonemes else {
            return false
        }
        let mine = Set(primaries)
        let theirs = Set(other.primaries)
        return mine.isSubset(of: theirs) || theirs.isSubset(of: mine)
    }
}
