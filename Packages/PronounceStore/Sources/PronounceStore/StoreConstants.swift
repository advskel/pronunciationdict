/// The values PronounceStore uses from `docs/spec/00-parameters.md`, each cited by its ID, and the
/// fixed values of the dictionary file that `04` §3 gives (REQ-ARCH-6).
internal enum StoreConstants {
    /// P-SRCH-7: the range of a key's popularity.
    internal static let popularity: ClosedRange<Int> = 1...255

    /// REQ-DB-2: the schema version this code writes and the only one it reads (REQ-DB-3).
    internal static let schemaVersion = 1

    /// REQ-DB-2: the license of the whole dictionary (D-22).
    internal static let license = "CC-BY-SA-4.0"

    /// REQ-DB-2: the `meta` key of the schema version.
    internal static let schemaVersionKey = "schema_version"

    /// REQ-DB-2: the `meta` key of the data version, the source manifest's date or its date and
    /// revision (D-212).
    internal static let dataVersionKey = "data_version"

    /// REQ-DB-2: the `meta` key of the license.
    internal static let licenseKey = "license"

    /// REQ-DB-2: the `meta` key of the number of entries.
    internal static let entryCountKey = "entry_count"

    /// REQ-DB-2: the `meta` key of the number of pronunciations.
    internal static let pronCountKey = "pron_count"
}
