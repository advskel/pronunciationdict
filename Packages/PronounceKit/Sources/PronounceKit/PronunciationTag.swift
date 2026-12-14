/// A tag on a pronunciation: a part of speech, a form, or a usage (P-ENT-3, REQ-ENT-5).
///
/// The merge turns a pronunciation's tags into its note (REQ-MRG-6).
public enum PronunciationTag: Sendable, Hashable, Comparable {
    /// An adjective.
    case adjective

    /// An adverb.
    case adverb

    /// A conjunction (D-98).
    case conjunction

    /// A determiner.
    case determiner

    /// An interjection (D-98).
    case interjection

    /// A noun.
    case noun

    /// A numeral (D-98).
    case numeral

    /// A past tense.
    case past

    /// A past participle.
    case pastParticiple

    /// A preposition (D-98).
    case preposition

    /// A present tense.
    case present

    /// A pronoun (D-98).
    case pronoun

    /// The stressed form of a word that is usually unstressed.
    case stressed

    /// What the pronunciation means or how it is used, such as "metal".
    case usage(String)

    /// A verb.
    case verb

    /// The tags that carry no text.
    private static let plainTags: [Self] = [
        .noun, .verb, .adjective, .adverb, .past, .pastParticiple, .present, .determiner,
        .pronoun, .preposition, .interjection, .conjunction, .numeral, .stressed,
    ]

    /// The code written in records (P-ENT-3).
    public var code: String {
        switch self {
        case .usage(let text):
            KitConstants.usageTagPrefix + text

        default:
            KitConstants.tagCodes[self] ?? ""
        }
    }

    /// The tag's place in the order of P-ENT-3, with every usage after the other tags.
    private var order: Int { Self.plainTags.firstIndex(of: self) ?? Self.plainTags.count }

    /// Reads a tag from its code.
    ///
    /// - Parameter code: A code of P-ENT-3, or `usage:` followed by its text.
    public init?(code: String) {
        if code.hasPrefix(KitConstants.usageTagPrefix) {
            self = .usage(String(code.dropFirst(KitConstants.usageTagPrefix.count)))
            return
        }
        guard let tag = Self.plainTags.first(where: { $0.code == code }) else {
            return nil
        }
        self = tag
    }

    /// Orders tags as P-ENT-3 lists them, then usages by their text in code-point order, the
    /// order a note is written in (REQ-MRG-6, D-110).
    ///
    /// - Parameters:
    ///   - lhs: One tag.
    ///   - rhs: Another tag.
    /// - Returns: True when `lhs` comes first.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        if case .usage(let left) = lhs, case .usage(let right) = rhs {
            return Array(left.unicodeScalars.map(\.value)).lexicographicallyPrecedes(
                right.unicodeScalars.map(\.value))
        }
        return lhs.order < rhs.order
    }
}
