import BARTG2P

/// swift-bart-g2p, the small model (REQ-FB-2), with its default settings.
extension BARTG2P: WordPredicting {
    /// Predicts a word with the model's default search.
    ///
    /// - Parameter word: The word.
    /// - Returns: Its pronunciation in Misaki notation, or nil.
    public func predict(word: String) -> String? {
        predict(word)
    }
}
