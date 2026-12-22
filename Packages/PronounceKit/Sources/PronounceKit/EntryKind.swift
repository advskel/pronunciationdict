/// What sort of thing an entry is, which the screens show as its category (REQ-ENT-1, P-ENT-1,
/// D-394).
public enum EntryKind: Sendable, Hashable, CaseIterable, Comparable {
    /// A company, a product, a shop, an app, or a website.
    case brand

    /// A character, a place, or a thing of a story or a game; its context is the series it comes
    /// from (D-395).
    case fiction

    /// A language or a people.
    case language

    /// A drug, by its brand or its ingredient.
    case medicine

    /// A god, a mythical figure, or a thing of a religion.
    case myth

    /// A name, such as a surname or a given name.
    case name

    /// A team, a school, a band, an agency, or a party.
    case organization

    /// A person.
    case person

    /// A place.
    case place

    /// A species, an asteroid, a chemical, a disease, or a part of the body.
    case science

    /// A film, a show, a book, a game, or a song.
    case title

    /// A specific thing whose kind its source does not tell.
    ///
    /// Only a record before the category step has it (REQ-CAT-1), and a favorite of an earlier
    /// version (D-397).
    case topic

    /// An ordinary word.
    case word

    /// The code written in records and in the dictionary (P-ENT-1).
    public var code: String { KitConstants.kindCodes[self] ?? "" }

    /// Whether a record of the kind may have a context: every kind but `word` and `name`, which
    /// get one, an article's title, only from the category step (REQ-ENT-2, D-395, D-415).
    public var allowsContext: Bool { self != .word && self != .name }

    /// Whether a record of the kind must give a context: a source that names a place, a person,
    /// an organization, or a topic says which (`04` §2).
    internal var needsContextInRecord: Bool {
        KitConstants.kindsWithRecordContext.contains(self)
    }

    /// The kind's place in display order (P-ENT-1).
    private var order: Int { KitConstants.kindOrder.firstIndex(of: self) ?? 0 }

    /// Finds the kind a code names.
    ///
    /// - Parameter code: A code of P-ENT-1.
    public init?(code: String) {
        guard let kind = Self.allCases.first(where: { $0.code == code }) else {
            return nil
        }
        self = kind
    }

    /// Orders kinds as P-ENT-1 lists them.
    ///
    /// - Parameters:
    ///   - lhs: One kind.
    ///   - rhs: Another kind.
    /// - Returns: True when `lhs` comes first.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.order < rhs.order
    }
}
