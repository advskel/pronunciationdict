/// A key of a record's JSON object, of any name, so that the reader sees every key, including
/// one the table of `04` §2 does not list (REQ-REC-3).
internal struct RecordKey: CodingKey, Sendable, Hashable {
    /// The key's name.
    internal let stringValue: String

    /// Always nil: a record's keys are names.
    internal var intValue: Int? { nil }

    /// Makes a key from its name.
    ///
    /// - Parameter stringValue: The name.
    internal init(stringValue: String) {
        self.stringValue = stringValue
    }

    /// Never makes a key from an index: a record's keys are names.
    internal init?(intValue _: Int) {
        nil
    }
}
