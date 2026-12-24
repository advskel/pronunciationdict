/// A page whose answer came in parts (REQ-REV-8).
extension WikipediaPage {
    /// Makes a page of what its parts say.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - revisions: The page's latest revision, empty for none.
    ///   - pageprops: The page properties.
    private init(title: String, revisions: [WikipediaRevision], pageprops: [String: String]) {
        self.title = title
        self.revisions = revisions
        self.pageprops = pageprops
    }

    /// This part of a page with the next one: the text and the properties of both, since either
    /// may stand in one part only.
    ///
    /// - Parameter next: The next part.
    /// - Returns: The page.
    internal func joined(with next: Self) -> Self {
        Self(
            title: title,
            revisions: next.revisions.isEmpty ? revisions : next.revisions,
            pageprops: pageprops.merging(next.pageprops) { _, later in later }
        )
    }
}
