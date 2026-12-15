/// A revision's slot, holding wikitext (D-155).
internal struct WikipediaSlot: Decodable {
    /// The wikitext, absent when the revision's text is hidden.
    internal let content: String?
}
