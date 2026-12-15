/// The fields of one record line as JSON gives them, before the rules are checked (`04` §2).
internal struct RecordLine: Decodable {
    /// The keys the table of `04` §2 lists for a record.
    private static let known: Set<String> = [
        "spelling", "kind", "context", "detail", "ref", "prons",
    ]

    /// The spelling.
    internal let spelling: String

    /// The kind's code.
    internal let kind: String

    /// The context, if present.
    internal let context: String?

    /// The detail, if present.
    internal let detail: String?

    /// The source's own reference, if present (D-158).
    internal let ref: String?

    /// The pronunciations.
    internal let prons: [RecordLinePronunciation]

    /// Reads the fields strictly (REQ-REC-3).
    ///
    /// - Parameter decoder: The decoder at the line's object.
    /// - Throws: `RecordError` for an unknown, absent, null, or mistyped field, or
    ///   `DecodingError` when the line is not an object.
    internal init(from decoder: any Decoder) throws {
        let fields = try RecordFields(decoder: decoder, known: Self.known)
        spelling = try fields.value(String.self, "spelling", isRequired: true) ?? ""
        kind = try fields.value(String.self, "kind", isRequired: true) ?? ""
        context = try fields.value(String.self, "context", isRequired: false)
        detail = try fields.value(String.self, "detail", isRequired: false)
        ref = try fields.value(String.self, "ref", isRequired: false)
        prons = try fields.objects(RecordLinePronunciation.self, "prons")
    }
}
