/// The fields of one pronunciation of a record line as JSON gives them (`04` §2).
internal struct RecordLinePronunciation: Decodable {
    /// The keys the table of `04` §2 lists for a pronunciation.
    private static let known: Set<String> = ["ipa", "lang", "label", "tags", "reviewed"]

    /// The pronunciation.
    internal let ipa: String

    /// The language code, if present.
    internal let lang: String?

    /// The label's code, if present.
    internal let label: String?

    /// The tags' codes; none when absent.
    internal let tags: [String]

    /// Whether it is reviewed; true when absent.
    internal let reviewed: Bool

    /// Reads the fields strictly (REQ-REC-3).
    ///
    /// - Parameter decoder: The decoder at the pronunciation's object.
    /// - Throws: `RecordError` for an unknown, absent, null, or mistyped field, or
    ///   `DecodingError` when the value is not an object.
    internal init(from decoder: any Decoder) throws {
        let fields = try RecordFields(decoder: decoder, known: Self.known)
        ipa = try fields.value(String.self, "ipa", isRequired: true) ?? ""
        lang = try fields.value(String.self, "lang", isRequired: false)
        label = try fields.value(String.self, "label", isRequired: false)
        tags = try fields.value([String].self, "tags", isRequired: false) ?? []
        reviewed = try fields.value(Bool.self, "reviewed", isRequired: false) ?? true
    }
}
