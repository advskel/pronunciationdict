/// One line of a file of records, read: its number and its record, or why it was rejected.
public struct RecordFileLine: Sendable {
    /// The line's number, from 1, for a log of rejected rows (REQ-IMP-2).
    public let number: Int

    /// The record, or why the line was rejected (REQ-REC-1, REQ-REC-3).
    public let result: Result<Record, RecordError>
}
