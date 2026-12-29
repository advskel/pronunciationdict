import PronounceKit

/// One native spelling of a card's native line, with the sound that goes with it (REQ-UI-11,
/// REQ-ENT-10, D-472).
public struct NativeForm: Sendable, Hashable {
    /// The spelling, which differs from the card's in more than capitals; nil when it does not, or
    /// is not known.
    public let spelling: NativeSpelling?

    /// The IPA, without slashes; empty when no sound is known (D-473).
    public let ipa: String

    /// The form with its spelling in lower case, which two forms that differ in capitals alone
    /// have in common (REQ-UI-11, R8-37).
    private var withoutCapitals: Self {
        Self(
            spelling: spelling.map { shown in
                NativeSpelling(
                    shown.text.lowercased(), traditional: shown.traditional?.lowercased())
            },
            ipa: ipa
        )
    }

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
    /// A form says nothing beside another when it is the same one, or when it differs from it in
    /// capitals alone (*Angélique*, *angélique*), and the first stays. A sound without a spelling
    /// is left out when another form has it with a spelling (*Alajbegovic*'s sound stands once,
    /// after Алајбеговић); one that no spelling has stays, since it is how the card's own spelling
    /// is said (REQ-UI-11, D-521).
    ///
    /// - Parameters:
    ///   - pronunciations: The language's pronunciations.
    ///   - spelling: The card's spelling, which no form repeats.
    /// - Returns: The forms; none when only the language is known.
    internal static func forms(of pronunciations: [Pronunciation], besides spelling: String)
        -> [Self]
    {
        let forms = pronunciations.map { pronunciation in
            Self(
                spelling: pronunciation.written.flatMap { $0.isShown(beside: spelling) ? $0 : nil },
                ipa: pronunciation.ipa
            )
        }
        let spelled = Set(forms.filter { $0.spelling != nil }.map(\.ipa))
        var seen: Set<Self> = []
        return forms.filter { form in
            let isSaid = form.spelling != nil || (!form.ipa.isEmpty && !spelled.contains(form.ipa))
            return isSaid && seen.insert(form.withoutCapitals).inserted
        }
    }
}
