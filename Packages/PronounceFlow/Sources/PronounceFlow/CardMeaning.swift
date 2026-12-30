import PronounceKit

/// One thing a card's sound names: an entry's kind, context, and detail (REQ-UI-10, D-396).
public struct CardMeaning: Sendable, Hashable {
    /// The kind (P-ENT-1).
    public let kind: EntryKind

    /// The context, or empty when the entry only says what the spelling is (P-ENT-5, D-395).
    public let context: String

    /// Whether the context is only the card's spelling, apart from capitals and accents, so that
    /// it tells the user nothing (*Texas*, a place named "Texas").
    public let contextIsSpelling: Bool

    /// The part in parentheses of a context that is otherwise the card's spelling, such as
    /// "drink" of "Mate (drink)" (REQ-UI-10); nil for any other context.
    public let qualifier: String?

    /// The detail, if any; nil for an entry the lookup built, whose card says what it was built
    /// from instead (REQ-UI-15).
    public let detail: String?

    /// Whether the AI pass wrote the detail, which is marked wherever it shows (REQ-UI-10,
    /// D-406).
    public let isDetailFromAI: Bool

    /// The parts of speech that go with the sound, of a word split by them (D-430); empty for any
    /// other meaning.
    public let sense: [PronunciationTag]

    /// The label `local` or `self` that the entry gives the sound and the card's pronunciation
    /// lost to another entry's label, which the meaning says instead (REQ-UI-11); nil for none.
    public let lostLabel: PronunciationLabel?

    /// The meaning's own spelling when it differs from the card's in capitals alone, such as
    /// "Route", a surname, on the card of *route* (REQ-UI-10, D-530); nil for any other meaning.
    public let spelling: String?

    /// The spelling to show before what names the meaning: its own, unless that has it already, as
    /// "Polish Mountain" has *Polish* (REQ-UI-10, D-530); nil when there is none to show.
    public var spellingBesideTag: String? {
        spelling.flatMap { title?.contains($0) == true ? nil : $0 }
    }

    /// Whether the detail stands in the context's place: the context is empty, or only the
    /// spelling (REQ-UI-10).
    ///
    /// A `fiction` meaning always shows its series, and a context that is the spelling stays
    /// when there is no detail to show instead.
    public var showsDetailAsTitle: Bool {
        detail != nil && (context.isEmpty || (contextIsSpelling && kind != .fiction))
    }

    /// What names the meaning after its kind: its context, or its detail in the context's
    /// place; nil when it has neither (REQ-UI-10).
    public var title: String? {
        if showsDetailAsTitle {
            return detail
        }
        return context.isEmpty ? nil : context
    }

    /// The detail when `title` does not show it already; nil otherwise (REQ-UI-10).
    public var detailBesideTitle: String? { showsDetailAsTitle ? nil : detail }

    /// Whether the meaning says nothing but its kind, so that another of the kind stands for it
    /// (REQ-UI-10).
    internal var isOnlyKind: Bool { context.isEmpty && detail == nil }

    /// The meaning by what a card shows of it, so that two that read alike are equal: one whose
    /// context is the spelling and one without a context, with the same detail (REQ-UI-10).
    internal var asShown: Self {
        Self(
            kind: kind,
            context: title ?? "",
            qualifier: qualifier,
            detail: detailBesideTitle,
            isDetailFromAI: detail != nil && isDetailFromAI,
            sense: sense,
            lostLabel: lostLabel
        )
    }

    /// Makes a meaning.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - context: The context, or empty.
    ///   - contextIsSpelling: Whether the context is only the card's spelling.
    ///   - qualifier: The part in parentheses of a context that is otherwise the spelling.
    ///   - detail: The detail, if any.
    ///   - isDetailFromAI: Whether the AI pass wrote the detail.
    ///   - sense: The parts of speech that go with the sound, for a split word.
    ///   - lostLabel: The label the card's pronunciation lost, if any.
    ///   - spelling: The meaning's own spelling when it differs from the card's in capitals alone.
    public init(
        kind: EntryKind,
        context: String = "",
        contextIsSpelling: Bool = false,
        qualifier: String? = nil,
        detail: String? = nil,
        isDetailFromAI: Bool = false,
        sense: [PronunciationTag] = [],
        lostLabel: PronunciationLabel? = nil,
        spelling: String? = nil
    ) {
        self.kind = kind
        self.context = context
        self.contextIsSpelling = contextIsSpelling
        self.qualifier = qualifier
        self.detail = detail
        self.isDetailFromAI = isDetailFromAI
        self.sense = sense
        self.lostLabel = lostLabel
        self.spelling = spelling
    }
}
