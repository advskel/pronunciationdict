/// The parts of an Xcode String Catalog (`.xcstrings`) that the screen-text tests read
/// (REQ-UI-4, R2-14).
internal struct StringCatalog: Decodable {
    /// One key's entry.
    internal struct Entry: Decodable {
        /// The key's text in each language, by language code.
        internal let localizations: [String: Localization]
    }

    /// A key's text in one language.
    internal struct Localization: Decodable {
        /// The text itself.
        internal let stringUnit: StringUnit
    }

    /// A text and its translation state.
    internal struct StringUnit: Decodable {
        /// The text.
        internal let value: String
    }

    /// The language the keys are written in.
    internal let sourceLanguage: String

    /// Each key's entry, by key.
    internal let strings: [String: Entry]
}
