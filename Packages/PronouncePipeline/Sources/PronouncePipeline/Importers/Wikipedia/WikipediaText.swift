import Foundation
import SwiftSoup

/// Turns a piece of wikitext, such as a bold term, into plain text (`05` §3, D-156).
///
/// Italic marks are dropped, a link gives the text it shows, and a few templates that carry or
/// decorate text give that text; SwiftSoup then decodes HTML entities and drops HTML tags,
/// citations, and comments. Any other template makes the text unreadable, so the importer
/// rejects it rather than guesses (REQ-IMP-2).
internal enum WikipediaText {
    /// The templates that write the ʻokina.
    private static let okinaTemplates: Set<String> = ["okina", "ʻ"]

    /// The templates whose second parameter is the text, in another language's markup.
    private static let languageTemplates: Set<String> = ["lang", "langr", "langx", "transl"]

    /// The templates that hold a citation or a note, which add no text.
    private static let noteTemplates: Set<String> = [
        "sfn", "sfnp", "efn", "refn", "r", "ref", "notetag", "cn", "citation needed",
    ]

    /// The start of a template that names its language, such as `lang-fr`.
    private static let languagePrefix = "lang-"

    /// The templates that write a space.
    private static let spaceTemplates: Set<String> = ["nbsp", "thinsp"]

    /// The templates that show their first parameter, which only `reading(_:)` keeps.
    private static let shownTemplates: Set<String> = [
        "nihongo", "nowrap", "nobr", "visible anchor", "vanchor", "transliteration", "script",
    ]

    /// The template of a measure, whose first two parameters are a number and its unit.
    private static let measureTemplate = "convert"

    /// How many parameters of a measure are shown.
    private static let measureParts = 2

    /// The ʻokina (U+02BB).
    private static let okina = "\u{02BB}"

    /// The HTML element of a citation.
    private static let citationElement = "ref"

    /// How many braces open or close a template: `{{` or `}}`.
    private static let braceMarkLength = 2

    /// The plain text of wikitext.
    ///
    /// - Parameter wikitext: The wikitext.
    /// - Returns: The text, trimmed, with single spaces; nil when it holds a template not known
    ///   here or comes to nothing.
    internal static func plain(_ wikitext: String) -> String? {
        guard let expanded = expandingTemplates(Wikitext.withoutComments(wikitext)) else {
            return nil
        }
        let unitalic = unlinked(expanded).replacing("''", with: "")
        // A brace left over is a template never closed: markup, not text.
        guard !unitalic.contains("{{"), let text = html(unitalic), !text.isEmpty else {
            return nil
        }
        return text
    }

    /// Wikitext with each link as the text it shows.
    ///
    /// - Parameter text: The wikitext.
    /// - Returns: The text.
    private static func unlinked(_ text: String) -> String {
        text.replacing(#/\[\[(?:[^|\]]*\|)?([^\]]*)\]\]/#) { match in
            match.output.1
        }
    }

    /// Wikitext without its comments and the templates that show no text, for a reader rather than
    /// an importer: what is not known here is left out, not refused (REQ-REV-8).
    ///
    /// - Parameter wikitext: The wikitext.
    /// - Returns: The wikitext, its links and marks still in it.
    internal static func withoutTemplates(_ wikitext: String) -> String {
        expandingTemplates(Wikitext.withoutComments(wikitext), leavingOutUnknown: true) ?? ""
    }

    /// The text of a line that `withoutTemplates(_:)` gave, as a reader sees it (REQ-REV-8).
    ///
    /// - Parameter line: The line.
    /// - Returns: The text, without the brackets that a template left empty.
    internal static func reading(_ line: String) -> String {
        let marked = unlinked(line).replacing(#/'{2,5}/#, with: "")
        let text = html(marked) ?? ""
        return text.replacing(#/\s*\([\s,;:]*\)/#, with: "")
            .replacing(#/\(\s*[,;:][\s,;:]*/#, with: "(")
            .replacing(#/[\s,;:]+\)/#, with: ")")
            .replacing(#/\s+([,.;:)])/#) { $0.output.1 }
    }

    /// The plain text of a short description, without marks of italics (D-423).
    ///
    /// A few pages write them in it, as in "Fictional school in ''Harry Potter''".
    ///
    /// - Parameter text: The description.
    /// - Returns: Its plain text, or nil when SwiftSoup cannot read it.
    internal static func description(_ text: String) -> String? {
        html(text.replacing("''", with: ""))
    }

    /// Whether a short description speaks of the page and not of what the page is about (D-455).
    ///
    /// - Parameter description: The description's plain text.
    /// - Returns: True for "Set index of articles on Greek mythology" or "Surname list", false for
    ///   "Several figures in Greek mythology".
    internal static func isAboutPage(_ description: String) -> Bool {
        let small = description.lowercased()
        return PipelineConstants.pageDescriptionStarts.contains(where: small.hasPrefix)
            || PipelineConstants.pageDescriptionPhrases.contains(where: small.contains)
    }

    /// Decodes HTML entities and drops tags, citations, and comments through SwiftSoup.
    ///
    /// - Parameter text: The text.
    /// - Returns: Its plain text, or nil when SwiftSoup cannot read it.
    internal static func html(_ text: String) -> String? {
        do {
            let document = try SwiftSoup.parseBodyFragment(text)
            try document.select(citationElement).remove()
            return try document.text()
        } catch {
            return nil
        }
    }

    /// Replaces each outermost template with the text it gives.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - leavingOutUnknown: Whether a template not known here is left out.
    /// - Returns: The text without templates, or nil when one is not known here and is not to be
    ///   left out.
    private static func expandingTemplates(_ text: String, leavingOutUnknown: Bool = false)
        -> String?
    {
        let characters = Array(text)
        let outermost = Wikitext.templates(in: characters).filter { $0.depth == 0 }
        guard !outermost.isEmpty else {
            return text
        }
        var result = ""
        var cursor = 0
        for template in outermost {
            guard let end = closingEnd(in: characters, from: template.start),
                let replacement = leavingOutUnknown
                    ? shown(by: template) : replacement(for: template)
            else {
                return nil
            }
            result += String(characters[cursor..<template.start]) + replacement
            cursor = end
        }
        return result + String(characters[cursor...])
    }

    /// The text a template shows a reader, as far as it is known here.
    ///
    /// - Parameter template: The template.
    /// - Returns: Its text; nothing for a template not known here.
    private static func shown(by template: WikiTemplate) -> String {
        if template.key == measureTemplate {
            return template.positional.prefix(measureParts).joined(separator: " ")
        }
        if shownTemplates.contains(template.key), let text = template.positional.first {
            return expandingTemplates(text, leavingOutUnknown: true) ?? ""
        }
        return replacement(for: template) ?? ""
    }

    /// The text a known template gives.
    ///
    /// - Parameter template: The template.
    /// - Returns: Its text, or nil when it is not known here.
    private static func replacement(for template: WikiTemplate) -> String? {
        let key = template.key
        if okinaTemplates.contains(key) {
            return okina
        }
        if noteTemplates.contains(key) {
            return ""
        }
        if spaceTemplates.contains(key) {
            return " "
        }
        if languageTemplates.contains(key), let text = template.positional.dropFirst().first {
            return expandingTemplates(text)
        }
        // {{lang-fr|text}} writes the language in its name and the text first.
        if key.hasPrefix(languagePrefix), let text = template.positional.first {
            return expandingTemplates(text)
        }
        return nil
    }

    /// Where the template that starts at an index ends, after its closing braces.
    ///
    /// - Parameters:
    ///   - characters: The text.
    ///   - start: Where the template's `{{` stands.
    /// - Returns: The index after its `}}`, or nil when it is not closed.
    private static func closingEnd(in characters: [Character], from start: Int) -> Int? {
        var depth = 0
        var index = start
        while index + 1 < characters.count {
            if characters[index] == "{", characters[index + 1] == "{" {
                depth += 1
                index += braceMarkLength
                continue
            }
            if characters[index] == "}", characters[index + 1] == "}" {
                depth -= 1
                index += braceMarkLength
                if depth == 0 {
                    return index
                }
                continue
            }
            index += 1
        }
        return nil
    }
}
