/// A model that predicts one word's pronunciation in Misaki notation (`03` §3.2), so that tests
/// can stand in for the small model (REQ-DEV-5).
public protocol WordPredicting {
    /// Predicts a word.
    ///
    /// - Parameter word: The word: small letters a to z and apostrophes (D-260).
    /// - Returns: Its pronunciation in Misaki notation, or nil when the model gives none.
    func predict(word: String) -> String?
}
