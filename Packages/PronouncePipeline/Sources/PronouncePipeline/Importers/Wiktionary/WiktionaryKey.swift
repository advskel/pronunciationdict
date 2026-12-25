/// A key of a Wiktionary extract's JSON object, read by name.
///
/// The keys are values of this struct rather than cases of an enum, so that a key's name is
/// written once and in full.
internal struct WiktionaryKey: CodingKey, Sendable {
    /// The key of the arguments of a template.
    internal static let args = Self(stringValue: "args")

    /// The key of the word that a sense is another way to write.
    internal static let altOf = Self(stringValue: "alt_of")

    /// The key of the categories of a sense.
    internal static let categories = Self(stringValue: "categories")

    /// The key of the text of a form.
    internal static let form = Self(stringValue: "form")

    /// The key of the word that a sense is a form of.
    internal static let formOf = Self(stringValue: "form_of")

    /// The key of the glosses of a sense.
    internal static let glosses = Self(stringValue: "glosses")

    /// The key of the transcription of a sound.
    internal static let ipa = Self(stringValue: "ipa")

    /// The key of the name of a template.
    internal static let name = Self(stringValue: "name")

    /// The key of the note of a sound.
    internal static let note = Self(stringValue: "note")

    /// The key of the free-text tags of a sound, which the extract could not map (R2-29).
    internal static let rawTags = Self(stringValue: "raw_tags")

    /// The key of the tags of a sound or a form.
    internal static let tags = Self(stringValue: "tags")

    /// The key's name.
    internal let stringValue: String

    /// Always nil: the keys are names.
    internal var intValue: Int? { nil }

    /// Makes a key from its name.
    ///
    /// - Parameter stringValue: The name.
    internal init(stringValue: String) {
        self.stringValue = stringValue
    }

    /// Never makes a key from an index: the keys are names.
    internal init?(intValue _: Int) {
        nil
    }
}
