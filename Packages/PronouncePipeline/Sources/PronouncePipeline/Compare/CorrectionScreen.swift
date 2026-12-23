import PronounceKit
import PronounceStore

/// Finds quickly that the lookup does not correct a word, so that few of the tens of thousands of
/// headwords need `DictionarySnapshot.lookupAnswers`, whose step 4 walks every key.
///
/// Step 4 corrects only to a key of P-SRCH-5's popularity, and the other keys can only stop it.
/// So a word that these keys alone do not correct is not corrected among all of them.
internal struct CorrectionScreen {
    /// The matcher over the keys a correction may lead to.
    private let matcher: KeyMatcher

    /// Makes a screen, with a key list of its own: tasks that share one spend their time on its
    /// reference count.
    ///
    /// - Parameter keys: The dictionary's keys that `gaps` counts (D-351).
    /// - Throws: `SearchKeyListError` when the keys are not in order.
    internal init(keys: [SearchKeyRow]) throws {
        var list = SearchKeyList()
        for row in keys where row.popularity >= PipelineConstants.correctedPopularity {
            try list.append(key: row.key, popularity: row.popularity, display: row.display)
        }
        matcher = KeyMatcher(list: list)
    }

    /// Whether the lookup may correct a word.
    ///
    /// - Parameter word: The word.
    /// - Returns: False when it surely does not.
    internal func mayCorrect(_ word: String) -> Bool {
        matcher.correction(of: word).automatic != nil
    }
}
