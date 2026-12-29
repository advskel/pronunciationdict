import PronounceKit

/// The values PronounceStore uses from `docs/spec/00-parameters.md`, each cited by its ID, and the
/// fixed values of the dictionary file that `04` §3 gives (REQ-ARCH-6).
internal enum StoreConstants {
    /// P-SRCH-7: the range of a key's popularity, held by PronounceKit (REQ-ARCH-6).
    internal static let popularity = PopularityScale.range

    /// REQ-DB-2: the schema version this code writes and the only one it reads (REQ-DB-3); 5
    /// since `rare_name` (REQ-DB-11, D-494), 4 since `pron` has `written` and `traditional`
    /// (D-472).
    internal static let schemaVersion = 5

    /// P-CONF-3: the confidence of an AI answer, which a row of `rare_name` leaves out
    /// (REQ-DB-11).
    internal static let rareNameConfidence = 0.9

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

    /// P-SRCH-8: the most recent searches kept (REQ-USR-1, D-253).
    internal static let recentSearchLimit = 50

    /// REQ-USR-1 to -4: the identifier of the phone's own data's first numbered migration.
    internal static let firstUserMigration = "1"

    /// REQ-USR-2, D-419: the identifier of the second, which adds the sound to `favorite`.
    internal static let secondUserMigration = "2"

    /// REQ-USR-7, D-255: what follows the base name of a damaged file set aside.
    internal static let damagedSuffix = "-damaged"

    /// P-FB-5: the most saved answers kept, the least recently used removed first (REQ-USR-3,
    /// D-262).
    internal static let savedAnswerLimit = 5_000
}
