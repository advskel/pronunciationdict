import PronounceKit
import PronounceStore

/// The other ways to submit a query: a tapped "Did you mean" word, recent search, or favorite,
/// and "Search instead" (`06` §2 to §4, REQ-UI-7, REQ-UI-15, REQ-UI-17, REQ-FLOW-6).
extension SearchModel {
    /// The texts step 4 leaves out after "Search instead": the correction turned down and the
    /// display texts of the entries it showed (D-285).
    ///
    /// A key shows an entry's spelling or its context, so each entry's two texts are left out.
    ///
    /// - Parameters:
    ///   - correction: The correction turned down.
    ///   - cards: The cards it showed.
    /// - Returns: The texts; never empty, since the correction's own text is among them.
    internal static func textsTurnedDown(_ correction: SearchCorrection, showing cards: [EntryCard])
        -> Set<String>
    {
        var texts: Set<String> = [correction.shown]
        for entry in cards.flatMap(\.entries) {
            texts.insert(entry.spelling)
            if !entry.context.isEmpty {
                texts.insert(entry.context)
            }
        }
        return texts
    }

    /// Submits a "Did you mean" word, as a suggestion is submitted (REQ-UI-15, D-249).
    ///
    /// - Parameter word: The word's text.
    public func submit(didYouMean word: String) async {
        await submit(suggestion: word)
    }

    /// Submits a recent search: its text goes in the field and is looked up (REQ-UI-7,
    /// REQ-FLOW-1).
    ///
    /// - Parameter search: The recent search.
    public func submit(recent search: RecentSearch) async {
        await submit(suggestion: search.query)
    }

    /// Runs a fresh lookup of a favorite's spelling, as a tapped recent search does (REQ-UI-17,
    /// REQ-USR-2).
    ///
    /// - Parameter favorite: The favorite.
    public func submit(favorite: FavoriteItem) async {
        await submit(suggestion: favorite.key.spelling)
    }

    /// After a correction, looks up the query as typed without correcting it: step 4 only
    /// offers "Did you mean", leaving out the correction turned down and the display texts of
    /// the entries it showed (REQ-FLOW-6, D-249, D-285).
    public func searchInstead() async {
        guard case .corrected(let correction, let cards) = content else {
            return
        }
        await lookUp(
            correction.typed,
            turnedDown: Self.textsTurnedDown(correction, showing: cards),
            filling: nil
        )
    }
}
