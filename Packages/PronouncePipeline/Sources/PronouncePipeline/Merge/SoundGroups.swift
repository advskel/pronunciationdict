import PronounceKit

/// The pronunciations of one entry that the merge joins into one, and those a drop-list row
/// removes together (REQ-MRG-2, REQ-MRG-7, REQ-MRG-10, D-208, D-215).
///
/// American forms are grouped by `SameSoundKey.keys(of:)`: forms the same-sound test links,
/// directly or through other forms of the entry, share a group, since the test itself is not
/// transitive (D-215). An original-language pronunciation is its own group, by its language and
/// exact text. The groups do not depend on the order the pronunciations come in (REQ-PIPE-2).
internal struct SoundGroups: Sendable {
    /// One group of pronunciations.
    internal enum Group: Sendable, Hashable {
        /// American forms, by their shared key.
        case american(SameSoundKey)

        /// An original-language pronunciation, by its language and exact text.
        case original(LanguageTag, ExactText)
    }

    /// The shared key of each American form of the entry.
    private let keys: [AmericanIPA: SameSoundKey]

    /// Groups the pronunciations of one entry.
    ///
    /// - Parameter identities: Every pronunciation of the entry, in any order.
    internal init(_ identities: some Sequence<PronunciationIdentity>) {
        keys = SameSoundKey.keys(of: identities.compactMap(\.americanForm))
    }

    /// Groups the pronunciations of one entry.
    ///
    /// - Parameter units: Every pronunciation of the entry, in any order.
    /// - Returns: The pronunciations of each group.
    internal static func grouping(_ units: [MergeUnit]) -> [Group: [MergeUnit]] {
        let groups = Self(units.map(\.identity))
        return Dictionary(grouping: units) { groups.group(of: $0.identity) }
    }

    /// The group of a pronunciation.
    ///
    /// - Parameter identity: One of the entry's pronunciations; one that is not gets the key
    ///   of its form taken alone.
    /// - Returns: Its group.
    internal func group(of identity: PronunciationIdentity) -> Group {
        switch identity {
        case .american(let form):
            .american(keys[form] ?? SameSoundKey(form))

        case .original(let language, let text):
            .original(language, text)
        }
    }
}
