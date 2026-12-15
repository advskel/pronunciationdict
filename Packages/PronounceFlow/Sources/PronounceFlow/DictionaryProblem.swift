import PronounceStore

/// Why the dictionary cannot be used, which is the only error a user ever sees (REQ-DB-3,
/// REQ-UI-16, `06` §4).
public enum DictionaryProblem: Error, Sendable, Hashable {
    /// The file is missing, is not a dictionary, or could not be read.
    case missingOrDamaged

    /// The file is of a schema version newer than this app supports.
    case tooNew

    /// The problem a read error stands for: too new for a newer schema version, otherwise missing
    /// or damaged (D-130); none for a cancelled read, since the file may be fine (R1-10).
    ///
    /// - Parameter error: The error of opening or reading the dictionary.
    public init?(_ error: DictionaryReadError) {
        if error == .cancelled {
            return nil
        }
        self = error.isNewerSchemaVersion ? .tooNew : .missingOrDamaged
    }
}
