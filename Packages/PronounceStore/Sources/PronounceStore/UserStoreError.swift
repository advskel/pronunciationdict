/// Why a read or a write of the phone's own data failed.
///
/// The app shows none of them (REQ-UI-16, REQ-USR-7).
public enum UserStoreError: Error, Sendable, Hashable {
    /// SQLite failed, or a row held a value of the wrong type; it carries the message.
    case database(String)
}
