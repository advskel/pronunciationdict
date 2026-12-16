/// The values of the `meta` table, read once when the dictionary is opened (REQ-DB-2,
/// REQ-READ-5, D-93).
public struct DictionaryFacts: Sendable, Hashable {
    /// The schema version, the only one this code supports (REQ-DB-3).
    public let schemaVersion: Int

    /// The source manifest's data version, its date or its date and revision, shown in About
    /// (REQ-UI-20, D-212).
    public let dataVersion: String

    /// The dictionary's license (D-22).
    public let license: String

    /// The number of entries.
    public let entryCount: Int

    /// The number of pronunciations.
    public let pronCount: Int

    /// Reads the facts from the rows of `meta`, refusing a schema version this code does not
    /// support (REQ-DB-3).
    ///
    /// - Parameter meta: The rows of `meta`, by key.
    /// - Throws: `DictionaryReadError.unsupportedSchemaVersion` for another schema version, and
    ///   `DictionaryReadError.notADictionary` when a value is missing or not a number.
    internal init(meta: [String: String]) throws(DictionaryReadError) {
        guard let version = meta[StoreConstants.schemaVersionKey] else {
            throw .notADictionary("meta has no \(StoreConstants.schemaVersionKey)")
        }
        guard version == String(StoreConstants.schemaVersion) else {
            throw .unsupportedSchemaVersion(version)
        }
        guard let dataValue = meta[StoreConstants.dataVersionKey],
            let licenseValue = meta[StoreConstants.licenseKey],
            let entries = meta[StoreConstants.entryCountKey].flatMap({ Int($0) }),
            let prons = meta[StoreConstants.pronCountKey].flatMap({ Int($0) })
        else {
            throw .notADictionary("meta lacks a value of REQ-DB-2")
        }
        schemaVersion = StoreConstants.schemaVersion
        dataVersion = dataValue
        license = licenseValue
        entryCount = entries
        pronCount = prons
    }
}
