/// A page's revision: its slots, of which the main one holds the wikitext (D-155).
internal struct WikipediaRevision: Decodable {
    /// The slots by name.
    internal let slots: [String: WikipediaSlot]
}
