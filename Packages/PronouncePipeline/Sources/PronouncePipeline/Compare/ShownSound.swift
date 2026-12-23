import PronounceKit

/// One American pronunciation that the app shows for a spelling, with its entry.
internal struct ShownSound: Sendable {
    /// The entry.
    internal let entry: Entry

    /// The pronunciation as the dictionary has it.
    internal let text: String

    /// The pronunciation in the form it is compared in.
    internal let form: AmericanIPA

    /// How well the sources support it.
    internal let support: SourceSupport

    /// Every American pronunciation of some entries, in the order the lookup shows them for a
    /// spelling (REQ-FLOW-4).
    ///
    /// - Parameters:
    ///   - entries: The entries of the spelling's key, in `sort` order; one that has the key by
    ///     its context or alias only is left out, since its sound is of another spelling.
    ///   - spelling: The spelling, as a reference writes it.
    /// - Returns: The sounds, first to last.
    internal static func all(of entries: [Entry], for spelling: String) -> [Self] {
        let key = SpellingKeys.searchKey(spelling)
        let spelled = entries.filter { SpellingKeys.searchKey($0.spelling) == key }
        return EntryOrder.places(of: spelled, typed: spelling).flatMap { place in
            spelled[place].pronunciations.compactMap { pronunciation in
                pronunciation.americanIPA.map { ipa in
                    Self(
                        entry: spelled[place],
                        text: pronunciation.ipa,
                        form: SoundsAlike.form(of: ipa),
                        support: SourceSupport(sources: pronunciation.sources)
                    )
                }
            }
        }
    }
}
