/// The fields of one pronunciation of a record line as JSON gives them (`04` §2).
internal struct RecordLinePronunciation: Decodable {
    /// The keys the table of `04` §2 lists for a pronunciation.
    private static let known: Set<String> = [
        "ipa", "lang", "label", "written", "traditional", "tags", "reviewed",
    ]

    /// The pronunciation; empty when absent, which only a native form may be (REQ-ENT-10).
    internal let ipa: String

    /// The native spelling, if present.
    internal let written: String?

    /// The native spelling in traditional characters, if present.
    internal let traditional: String?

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
        lang = try fields.value(String.self, "lang", isRequired: false)
        let isAmerican = lang == nil || lang == LanguageTag.americanEnglish.code
        let sound = try fields.value(String.self, "ipa", isRequired: isAmerican)
        guard sound?.isEmpty != true else {
            // REQ-REC-3: a sound that is not known is left out, never written as empty text.
            throw RecordError(field: "ipa", problem: .emptyText)
        }
        ipa = sound ?? ""
        written = try fields.value(String.self, "written", isRequired: false)
        traditional = try fields.value(String.self, "traditional", isRequired: false)
        label = try fields.value(String.self, "label", isRequired: false)
        tags = try fields.strings("tags")
        reviewed = try fields.value(Bool.self, "reviewed", isRequired: false) ?? true
    }
}
