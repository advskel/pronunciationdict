/// Trimming the spaces that the source files put around their fields.
extension StringProtocol {
    /// The text without spaces at either end.
    internal var trimmingSpaces: String {
        String(drop { $0 == " " }.reversed().drop { $0 == " " }.reversed())
    }
}
