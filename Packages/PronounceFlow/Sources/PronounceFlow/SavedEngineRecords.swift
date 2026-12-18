/// One engine's records in a saved answer, as the `records` column keeps them (REQ-USR-3).
///
/// Each engine's records are kept apart, so that combining answers and refreshing a saved
/// answer know which engine gave what (REQ-FB-6, REQ-SAVE-2).
internal struct SavedEngineRecords: Codable, Sendable, Hashable {
    /// The engine's source code.
    internal let engine: String

    /// Its records, each a line of the record format (`04` §2).
    internal let records: [String]
}
