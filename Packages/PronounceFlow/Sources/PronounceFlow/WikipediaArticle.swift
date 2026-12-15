import Foundation

/// A Wikipedia article that gives a pronunciation, which the card links to (REQ-UI-13, D-159).
public struct WikipediaArticle: Sendable, Hashable {
    /// The article's title, shown as plain text (REQ-SEC-4).
    public let title: String

    /// The article's address: the title with its spaces written as underscores, percent-encoded
    /// for a path (D-159).
    public var url: URL? {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "?#%;")
        let path = title.replacing(" ", with: "_").addingPercentEncoding(
            withAllowedCharacters: allowed)
        return path.flatMap { URL(string: FlowConstants.wikipediaArticleBase + $0) }
    }

    /// Makes an article.
    ///
    /// - Parameter title: The article's title.
    public init(title: String) {
        self.title = title
    }
}
