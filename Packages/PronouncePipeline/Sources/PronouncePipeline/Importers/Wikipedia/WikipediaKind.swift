import PronounceKit

/// Decides the kind of a Wikipedia article's entries: by the lead's first infobox that gives one
/// (table 3.2), then by the title (A-21, D-167, D-220, D-221).
internal enum WikipediaKind {
    /// The word that starts or ends an infobox template's name.
    private static let infoboxWord = "infobox"

    /// The parameter of a musical artist's infobox that says whether it is a group.
    private static let backgroundParameter = "background"

    /// What separates a place's name from its region in a title (`05` §3).
    private static let titleComma = ", "

    /// Whether a template is an infobox: its name starts or ends with "infobox", or it is one of
    /// the box infoboxes such as *Drugbox* and *Speciesbox* (D-166, D-167, R2-35).
    ///
    /// Other templates whose names end in "box", such as *Quote box* and *Succession box*, are
    /// not.
    ///
    /// - Parameter name: The template's folded name.
    /// - Returns: True for an infobox.
    internal static func isInfobox(_ name: String) -> Bool {
        name.hasPrefix(infoboxWord) || name.hasSuffix(infoboxWord)
            || PipelineConstants.boxInfoboxes.contains(name)
    }

    /// The lead's first infobox, outside any other template.
    ///
    /// - Parameter templates: The lead's templates.
    /// - Returns: The infobox, if the lead has one.
    internal static func firstInfobox(in templates: [WikiTemplate]) -> WikiTemplate? {
        templates.first { $0.depth == 0 && isInfobox($0.key) }
    }

    /// The kind of an article.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - templates: The lead's templates.
    ///   - shortDescription: The article's short description, which tells a band (D-220).
    /// - Returns: The kind (D-167).
    internal static func kind(
        title: String, templates: [WikiTemplate], shortDescription: String?
    ) -> EntryKind {
        // D-221: an infobox that gives no kind leaves it to the next one, then to the title.
        let infobox = templates.first { template in
            template.depth == 0 && isInfobox(template.key)
                && !PipelineConstants.infoboxesWithoutKind.contains(reportName(of: template))
        }
        if let infobox {
            let kind = kind(ofInfobox: infobox, shortDescription: shortDescription)
            return kind == .person && isOfScriptureOrMyth(shortDescription) ? .myth : kind
        }
        if PipelineConstants.nameTitleEndings.contains(where: title.hasSuffix) {
            return .name
        }
        // R2-35: a comma inside the title's parentheses is not the place's comma.
        let plain = withoutParentheses(title)
        if let comma = plain.range(of: titleComma) {
            let region = " " + words(of: plain[comma.upperBound...]).joined(separator: " ") + " "
            let isPerson = PipelineConstants.peeragePhrases.contains { region.contains(" \($0) ") }
            return isPerson ? .person : .place
        }
        return .topic
    }

    /// Whether a short description tells of a figure of scripture or myth, whose infobox is a
    /// person's: "Biblical prophet known for building an ark" (table 3.2, D-423).
    ///
    /// - Parameter description: The article's short description.
    /// - Returns: True when it has one of the phrases, and is not about a scholar of them.
    private static func isOfScriptureOrMyth(_ description: String?) -> Bool {
        guard let text = description?.lowercased() else {
            return false
        }
        return PipelineConstants.scripturePhrases.contains(where: text.contains)
            && !text.contains(PipelineConstants.scholarWord)
    }

    /// The kind an infobox gives by table 3.2: `topic` for any infobox the rows do not name.
    ///
    /// - Parameters:
    ///   - infobox: The infobox.
    ///   - shortDescription: The article's short description (D-220).
    /// - Returns: The kind.
    internal static func kind(ofInfobox infobox: WikiTemplate, shortDescription: String?)
        -> EntryKind
    {
        let name = reportName(of: infobox)
        if name == PipelineConstants.musicalArtistInfobox {
            // D-167, D-220: a group by its background, or without one by its short description.
            guard let background = infobox.named[backgroundParameter] else {
                let described = Set(words(of: shortDescription ?? ""))
                return described.isDisjoint(with: PipelineConstants.groupWords)
                    ? .person : .organization
            }
            return background.lowercased() == PipelineConstants.groupBackground
                ? .organization : .person
        }
        if name == PipelineConstants.nameInfobox {
            return .name
        }
        // R2-35: a slash, as in *person/wikidata*, separates words as a space does.
        let padded = " " + words(of: name).joined(separator: " ") + " "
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
        let name = key.hasPrefix(infoboxWord) ? String(key.dropFirst(infoboxWord.count)) : key
        return name.trimmingCharacters(in: .whitespaces)
    }

    /// A title without its parenthesized parts, such as "(economist, born 1922)" (R2-35, D-204).
    ///
    /// - Parameter title: The title.
    /// - Returns: The rest, with single spaces.
    internal static func withoutParentheses(_ title: String) -> String {
        var kept = ""
        var depth = 0
        for character in title {
            if character == "(" {
                depth += 1
            } else if character == ")", depth > 0 {
                depth -= 1
            } else if depth == 0 {
                kept.append(character)
            }
        }
        return kept.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The words of a text in small letters, split at anything that is not a letter or a digit.
    ///
    /// - Parameter text: The text.
    /// - Returns: The words.
    private static func words(of text: some StringProtocol) -> [String] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}
