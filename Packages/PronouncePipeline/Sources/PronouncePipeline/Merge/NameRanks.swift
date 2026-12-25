/// What the Census name lists know of one spelling: its rank in each list (A-9, D-96).
internal struct NameRanks: Sendable, Hashable {
    /// Its rank among last names, if listed.
    internal var surname: Int?

    /// Its rank among first names, if listed.
    internal var given: Int?

    /// The share of its bearers who are Asian, if it is listed as a last name (REQ-MRG-14).
    internal var asianShare: Double?

    /// The better of its ranks, for popularity (REQ-IDX-2, D-113).
    internal var best: Int? { [surname, given].compactMap(\.self).min() }

    /// The detail of a `name` entry (REQ-ENT-6, D-113).
    internal var detail: String? {
        switch (surname, given) {
        case (.some, .some):
            PipelineConstants.bothNamesDetail

        case (.some, nil):
            PipelineConstants.surnameDetail

        case (nil, .some):
            PipelineConstants.givenNameDetail

        case (nil, nil):
            nil
        }
    }
}
