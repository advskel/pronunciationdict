/// Why a favorite's copy could not be read (REQ-USR-2, D-251).
public enum EntryCopyError: Error, Sendable, Hashable {
    /// An entry or a pronunciation that breaks a rule of `04` §1.
    case invalid(EntryError)

    /// The text is not the JSON of one or more entries.
    case notACopy

    /// A kind, label, or language code that names nothing.
    case unknownCode(String)
}
