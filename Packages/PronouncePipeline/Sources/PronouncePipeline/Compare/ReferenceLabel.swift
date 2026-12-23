import PronounceKit

/// What a reference says its sounds are for: a part of speech, or one person or place
/// (REQ-EVAL-7).
internal enum ReferenceLabel: Hashable, Sendable {
    /// Something else, such as a trademark, which limits nothing.
    case other

    /// A part of speech or a verb form.
    case partOfSpeech(PronunciationTag)

    /// One person.
    case person

    /// One place.
    case place

    /// The kinds of our entries that a sound for one person or place is compared with; none
    /// when the label names neither.
    internal var kinds: Set<EntryKind> {
        switch self {
        case .person:
            [.person, .name]

        case .place:
            [.place]

        case .other, .partOfSpeech:
            []
        }
    }

    /// Reads a label's code from a table.
    ///
    /// - Parameter code: `person`, `place`, `other`, or a part of speech's code of P-ENT-3.
    internal init?(code: String) {
        switch code {
        case "person":
            self = .person

        case "place":
            self = .place

        case "other":
            self = .other

        default:
            guard let tag = PronunciationTag(code: code), tag.isInSense else {
                return nil
            }
            self = .partOfSpeech(tag)
        }
    }
}
