import FoundationModels
import PronounceKit

/// The kind Apple's on-phone model gives, through guided generation: a fixed choice, where only
/// a place, a person, an organization, or a topic carries a context (D-263).
@available(iOS 26, macOS 26, *)
@Generable
internal enum GuidedKind {
    /// A first name or a surname.
    case name

    /// An organization, with its title.
    case organization(title: String)

    /// A person, with their full name.
    case person(fullName: String)

    /// A place, with its town or city and its state or country.
    case place(townAndRegion: String)

    /// A topic, with its title.
    case topic(title: String)

    /// A word.
    case word

    /// The kind and the context it carries (P-ENT-1, P-ENT-5).
    internal var kindAndContext: (kind: EntryKind, context: String) {
        switch self {
        case .name:
            (.name, "")

        case .organization(let title):
            (.organization, title)

        case .person(let fullName):
            (.person, fullName)

        case .place(let townAndRegion):
            (.place, townAndRegion)

        case .topic(let title):
            (.topic, title)

        case .word:
            (.word, "")
        }
    }
}
