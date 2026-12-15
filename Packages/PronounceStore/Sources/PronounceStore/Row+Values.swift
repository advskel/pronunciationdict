import GRDB

/// Reading a row's values without the risk of a crash.
extension Row {
    /// A column's value, decoded through GRDB's throwing accessor, so that a value of the wrong
    /// type is an error and never stops the process (REQ-READ-1, REQ-DB-3, R1-9).
    ///
    /// - Parameters:
    ///   - column: The column's name.
    ///   - table: The table the row comes from, named in the error.
    /// - Returns: The value, of the type the caller asks for; an optional type reads NULL as nil.
    /// - Throws: `DictionaryReadError.damaged` when the column is missing, is NULL where a value
    ///   is required, or holds a value of another type.
    internal func value<Value: DatabaseValueConvertible>(_ column: String, in table: String)
        throws(DictionaryReadError) -> Value
    {
        do {
            return try decode(Value.self, forColumn: column)
        } catch {
            throw .damaged("\(table).\(column): \(error)")
        }
    }
}
