import PronounceKit

/// One native spelling of a card's native line, with the sound that goes with it (REQ-UI-11,
/// REQ-ENT-10, D-472).
public struct NativeForm: Sendable, Hashable {
    /// The spelling, which differs from the card's in more than capitals; nil when it does not, or
    /// is not known.
    public let spelling: NativeSpelling?

    /// The IPA, without slashes; empty when no sound is known (D-473).
    public let ipa: String

    /// Makes a form.
    ///
    /// - Parameters:
    ///   - spelling: The spelling to show, or nil.
    ///   - ipa: The IPA, or empty.
    public init(spelling: NativeSpelling?, ipa: String) {
        self.spelling = spelling
        self.ipa = ipa
    }

    /// The forms of one language on a card (REQ-UI-11): each spelling with its own sound, in the
    /// entries' order, one that says nothing beside another left out.
    ///
    /// - Parameters:
    ///   - pronunciations: The language's pronunciations.
    ///   - spelling: The card's spelling, which no form repeats.
    /// - Returns: The forms; none when only the language is known.
    internal static func forms(of pronunciations: [Pronunciation], besides spelling: String)
        -> [Self]
    {
        var seen: Set<Self> = []
        let forms = pronunciations.map { pronunciation in
            Self(
                spelling: pronunciation.written.flatMap { $0.isShown(beside: spelling) ? $0 : nil },
                ipa: pronunciation.ipa
            )
        }
        return forms.filter { form in
            (form.spelling != nil || !form.ipa.isEmpty) && seen.insert(form).inserted
        }
    }
}
