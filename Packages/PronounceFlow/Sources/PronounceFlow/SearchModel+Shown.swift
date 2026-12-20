import PronounceStore

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// What the screen reads from the model besides its content: which empty-field view shows, the
/// dictionary's facts, and the lookup's time for the Debug line (`06` §2, §5, REQ-UI-24).
extension SearchModel {  // swiftlint:disable:this extension_access_modifier
    /// Whether the empty field shows the hint: only when there is no recent search (REQ-UI-7,
    /// D-130).
    public var showsHint: Bool {
        content == .hint && userData.recentSearches.isEmpty
    }

    /// Whether the empty field shows the recent searches (REQ-UI-7).
    public var showsRecentSearches: Bool {
        content == .hint && !userData.recentSearches.isEmpty
    }

    /// Every source of the dictionary, in rank order, for Data sources (REQ-READ-4, REQ-UI-19).
    public var sources: [DictionarySource] { dictionary?.sources ?? [] }

    /// The dictionary's data version, for About (REQ-UI-20); nil until it is open.
    public var dataVersion: String? { dictionary?.dataVersion }

    /// Notes that the latest lookup's first card is on screen, ending its time for the Debug line.
    ///
    /// REQ-UI-24, P-DEV-4, D-369: the screen calls it in a Debug build only. A card of an earlier
    /// lookup, or a second call, changes nothing.
    public func firstCardAppeared() {
        guard let timer = lookupTimer, timer.lookup == latest else {
            return
        }
        lookupTime = timer.elapsed()
        lookupTimer = nil
    }
}
