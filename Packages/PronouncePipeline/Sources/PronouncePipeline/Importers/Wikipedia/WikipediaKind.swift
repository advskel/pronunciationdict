import PronounceKit

/// Decides the kind of a Wikipedia article's entries: by the lead's first infobox (table 3.2),
/// then by the title (A-21, D-167).
internal enum WikipediaKind {
    /// The start of an infobox template's name.
    private static let infoboxPrefix = "infobox"

    /// The end of a box template's name that is an infobox too, such as *Drugbox*.
    private static let boxSuffix = "box"

    /// The parameter of a musical artist's infobox that says whether it is a group.
    private static let backgroundParameter = "background"

    /// What separates a place's name from its region in a title (`05` §3).
    private static let titleComma = ", "

    /// Whether a template is an infobox: its name starts with "infobox", or ends with "box" as
    /// *Drugbox*, *Chembox*, and *Speciesbox* do (D-166, D-167).
    ///
    /// - Parameter name: The template's folded name.
    /// - Returns: True for an infobox.
    internal static func isInfobox(_ name: String) -> Bool {
        name.hasPrefix(infoboxPrefix) || name.hasSuffix(boxSuffix)
    }

    /// The kind of an article.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - templates: The lead's templates.
    /// - Returns: The kind (D-167).
    internal static func kind(title: String, templates: [WikiTemplate]) -> EntryKind {
        if let infobox = templates.first(where: { $0.depth == 0 && isInfobox($0.key) }) {
            return kind(ofInfobox: infobox)
        }
        if PipelineConstants.nameTitleEndings.contains(where: title.hasSuffix) {
            return .name
        }
        if let comma = title.range(of: titleComma) {
            let region = title[comma.upperBound...].lowercased()
            let words = Set(region.split { !$0.isLetter }.map(String.init))
            return words.isDisjoint(with: PipelineConstants.peerageWords) ? .place : .person
        }
        return .topic
    }

    /// The kind an infobox gives by table 3.2: `topic` for any infobox the rows do not name.
    ///
    /// - Parameter infobox: The infobox.
    /// - Returns: The kind.
    internal static func kind(ofInfobox infobox: WikiTemplate) -> EntryKind {
        let name = reportName(of: infobox)
        if name == PipelineConstants.musicalArtistInfobox,
            infobox.named[backgroundParameter]?.lowercased() == PipelineConstants.groupBackground
        {
            return .organization
        }
        if name == PipelineConstants.nameInfobox {
            return .name
        }
        let padded = " \(name) "
        for row in PipelineConstants.infoboxKinds
        where row.words.contains(where: { padded.contains(" \($0) ") }) {
            return row.kind
        }
        return .topic
    }

    /// The name of an infobox as the report lists it: its folded name without "infobox".
    ///
    /// - Parameter infobox: The infobox.
    /// - Returns: The name.
    internal static func reportName(of infobox: WikiTemplate) -> String {
        let key = infobox.key
        let name = key.hasPrefix(infoboxPrefix) ? String(key.dropFirst(infoboxPrefix.count)) : key
        return name.trimmingCharacters(in: .whitespaces)
    }
}
