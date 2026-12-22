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
        let linked = expanded.replacing(#/\[\[(?:[^|\]]*\|)?([^\]]*)\]\]/#) { match in
            match.output.1
        }
        let unitalic = linked.replacing("''", with: "")
        // A brace left over is a template never closed: markup, not text.
        guard !unitalic.contains("{{"), let text = html(unitalic), !text.isEmpty else {
            return nil
        }
        return text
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
    /// - Parameter text: The text.
    /// - Returns: The text without templates, or nil when one is not known here.
    private static func expandingTemplates(_ text: String) -> String? {
        let characters = Array(text)
        let outermost = Wikitext.templates(in: characters).filter { $0.depth == 0 }
        guard !outermost.isEmpty else {
            return text
        }
        var result = ""
        var cursor = 0
        for template in outermost {
            guard let end = closingEnd(in: characters, from: template.start),
                let replacement = replacement(for: template)
            else {
                return nil
            }
            result += String(characters[cursor..<template.start]) + replacement
            cursor = end
        }
        return result + String(characters[cursor...])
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
