import PronounceKit

/// What the review says of an entry of a word it covers (REQ-REV-4): the whole word, or the entry
/// of one of its groups.
internal struct ReviewedWord: Sendable, Hashable {
    /// The parts of speech that go with the sounds, the main one first; none for a whole word.
    internal var sense: [PronunciationTag] = []

    /// The usage that tells the meaning, one of the sources' own (D-437), if any.
    internal var hint: String?

    /// The group's first sound, in its stored form, or nil for a whole word.
    internal var firstSound: AmericanIPA?

    /// The group's place among the word's, 0 for the one most people mean.
    internal var place = 0

    /// Which tags the notes say.
    internal var noted: NotedTags { sense.isEmpty ? .withoutSense : .circumstances }

    /// Puts the group's first sound first, behind only those of the override list.
    ///
    /// - Parameter merged: The entry's pronunciations, in REQ-MRG-3's order.
    internal func lead(_ merged: inout [MergedPronunciation]) {
        guard let firstSound,
            let index = merged.firstIndex(where: { joined in
                joined.units.contains { $0.isSame(as: firstSound) }
            }),
            !merged[index].isOverridden
        else {
            return
        }
        let first = merged.remove(at: index)
        merged.insert(first, at: merged.prefix(while: \.isOverridden).count)
    }
}
