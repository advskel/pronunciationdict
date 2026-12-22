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
    private var order: Int {
        KitConstants.tagOrder.firstIndex(of: self) ?? KitConstants.tagOrder.count
    }

    /// Whether the tag can stand in a sense: a part of speech or a verb form (REQ-ENT-1).
    public var isInSense: Bool {
        switch self {
        case .stressed, .usage:
            false

        default:
            true
        }
    }

    /// Reads a tag from its code.
    ///
    /// - Parameter code: A code of P-ENT-3, or `usage:` followed by its text.
    public init?(code: String) {
        if code.hasPrefix(KitConstants.usageTagPrefix) {
            self = .usage(String(code.dropFirst(KitConstants.usageTagPrefix.count)))
            return
        }
        guard let tag = KitConstants.tagOrder.first(where: { $0.code == code }) else {
            return nil
        }
        self = tag
    }

    /// Tags written as one text, as `entry.sense` stores them (REQ-DB-1).
    ///
    /// Their codes stand in order, with a comma and a space between them.
    ///
    /// - Parameter tags: The tags, none a usage.
    /// - Returns: The text, or nil for no tag.
    public static func text(of tags: [Self]) -> String? {
        tags.isEmpty ? nil : tags.map(\.code).joined(separator: KitConstants.tagSeparator)
    }

    /// Reads tags written by `text(of:)`.
    ///
    /// - Parameter text: The text, or nil for no tag.
    /// - Returns: The tags, in order.
    /// - Throws: `EntryError.invalidSense` when some part is no tag.
    public static func tags(from text: String?) throws(EntryError) -> [Self] {
        guard let text else {
            return []
        }
        let codes = text.components(separatedBy: KitConstants.tagSeparator)
        let tags = codes.compactMap(Self.init(code:))
        guard tags.count == codes.count else {
            throw .invalidSense
        }
        return tags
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
