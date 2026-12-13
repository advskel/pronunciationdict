/// What sort of thing an entry is (REQ-ENT-1, P-ENT-1, A-1).
public enum EntryKind: Sendable, Hashable, CaseIterable, Comparable {
    /// A name, such as a surname or a given name.
    case name

    /// A specific organization.
    case organization

    /// A specific person.
    case person

    /// A specific place.
    case place

    /// A specific thing that is not a place, a person, or an organization.
    case topic

    /// An ordinary word.
    case word

    /// The code written in records and in the dictionary (P-ENT-1).
    public var code: String { KitConstants.kindCodes[self] ?? "" }

    /// Whether the entry names one specific thing, so that it needs a context (REQ-ENT-2).
    public var isSpecific: Bool { self != .word && self != .name }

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
