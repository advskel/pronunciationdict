/// Why a dictionary file cannot be opened or read (REQ-DB-3, `06` §4).
public enum DictionaryReadError: Error, Sendable, Hashable {
    /// The task that ran the read was cancelled. The file may be fine, so a caller can try the
    /// read again; it is not a dictionary problem (REQ-DB-3, R1-10).
    case cancelled

    /// A row breaks a rule of the entry model, or holds a value of the wrong type; it carries the
    /// reason.
    case damaged(String)

    /// SQLite failed while reading; it carries its message.
    case database(String)

    /// No file at the path; it carries the path.
    case missing(String)

    /// The file is not a database, or not a dictionary; it carries what was found.
    case notADictionary(String)

    /// The file's schema version is not the one this code supports; it carries that version.
    case unsupportedSchemaVersion(String)

    /// Whether the file is of a schema version newer than this code supports, so that the app can
    /// say the dictionary is too new rather than missing or damaged (REQ-DB-3, D-130).
    public var isNewerSchemaVersion: Bool {
        guard case .unsupportedSchemaVersion(let version) = self, let number = Int(version) else {
            return false
        }
        return number > StoreConstants.schemaVersion
    }
}
