import PronounceKit

/// What an importer made of its source: records, rejected rows, and the count of rows read
/// (REQ-IMP-1, REQ-IMP-2).
internal struct ImportResult {
    /// How many rows the source holds: lines, entries, or keys.
    internal let rowsRead: Int

    /// The records, in order.
    internal let records: [Record]

    /// The rows rejected or skipped, with their reasons.
    internal let rejects: [RejectedRow]

    /// The entries A-6's check lists: a flap and no t in the spelling (D-88); empty for a
    /// source without flaps.
    internal let flapsWithoutT: [String]
}
