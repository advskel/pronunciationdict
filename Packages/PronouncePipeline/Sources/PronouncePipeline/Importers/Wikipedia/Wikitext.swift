/// Reads the parts of a lead's wikitext that the Wikipedia importer needs: its templates, with
/// their nesting, and its bold terms (`05` §3, D-156).
///
/// It reads no more of wikitext than that: links and other markup are left in the text.
internal enum Wikitext {
    /// The marks of a bold term.
    private static let boldMark: [Character] = ["'", "'", "'"]

    /// How many marks make bold and italic together.
    private static let boldItalicLength = 5

    /// How many characters a doubled mark has, such as `{{`, `}}`, `[[`, or `]]`.
    private static let doubledMarkLength = 2

    /// Removes HTML comments, which can hide a template (D-156).
    ///
    /// - Parameter text: The wikitext.
    /// - Returns: The text without `<!-- … -->`; an unclosed comment runs to the end.
    internal static func withoutComments(_ text: String) -> String {
        var result = ""
        var rest = text[...]
        while let open = rest.range(of: "<!--") {
            result += rest[..<open.lowerBound]
            guard let close = rest[open.upperBound...].range(of: "-->") else {
                return result
            }
            rest = rest[close.upperBound...]
        }
        return result + rest
    }

    /// Every template of the text, outermost first where they start together.
    ///
    /// - Parameter characters: The text's characters.
    /// - Returns: The templates, by where they start.
    internal static func templates(in characters: [Character]) -> [WikiTemplate] {
        var found: [WikiTemplate] = []
        var open: [Int] = []
        var index = 0
        while index + 1 < characters.count {
            if characters[index] == "{", characters[index + 1] == "{" {
                open.append(index)
                index += doubledMarkLength
                continue
            }
            if characters[index] == "}", characters[index + 1] == "}", let start = open.popLast() {
                let parts = arguments(of: Array(characters[(start + doubledMarkLength)..<index]))
                found.append(template(parts: parts, start: start, depth: open.count))
                index += doubledMarkLength
                continue
            }
            index += 1
        }
        return withOutermost(found.sorted { $0.start < $1.start }, in: characters)
    }

    /// Gives each nested template the name of its outermost template and the field it stands
    /// in: a field of the nearest infobox that encloses it, or else of its outermost template
    /// (D-203), so that an infobox embedded in another's `module` field is read as itself.
    ///
    /// - Parameters:
    ///   - templates: The templates, by where they start.
    ///   - characters: The text's characters.
    /// - Returns: The same templates, each nested one naming its outermost and its field.
    private static func withOutermost(_ templates: [WikiTemplate], in characters: [Character])
        -> [WikiTemplate]
    {
        var enclosing: [WikiTemplate] = []
        var result: [WikiTemplate] = []
        for template in templates {
            enclosing.removeLast(max(0, enclosing.count - template.depth))
            defer {
                enclosing.append(template)
            }
            guard let outermost = enclosing.first else {
                result.append(template)
                continue
            }
            var nested = WikiTemplate(
                name: template.name,
                positional: template.positional,
                named: template.named,
                start: template.start,
                depth: template.depth,
                outermost: outermost.name
            )
            let parent = enclosing.last { WikipediaKind.isInfobox($0.key) } ?? outermost
            nested.field = field(at: template.start, inside: parent.start, of: characters)
            result.append(nested)
        }
        return result
    }

    /// The named parameter of an enclosing template that a position stands in (D-203).
    ///
    /// - Parameters:
    ///   - position: Where a nested template starts.
    ///   - start: Where the enclosing template starts.
    ///   - characters: The text's characters.
    /// - Returns: The parameter's name, trimmed, in small letters, with underscores as spaces;
    ///   nil for a positional parameter.
    internal static func field(at position: Int, inside start: Int, of characters: [Character])
        -> String?
    {
        var depth = 0
        var bar: Int?
        var index = start + doubledMarkLength
        while index < position {
            let pair =
                index + 1 < characters.count ? [characters[index], characters[index + 1]] : []
            if pair == ["{", "{"] || pair == ["[", "["] {
                depth += 1
                index += doubledMarkLength
                continue
            }
            if pair == ["}", "}"] || pair == ["]", "]"] {
                depth -= 1
                index += doubledMarkLength
                continue
            }
            if characters[index] == "|", depth == 0 {
                bar = index
            }
            index += 1
        }
        guard let bar else {
            return nil
        }
        let text = characters[(bar + 1)..<position]
        guard let equals = text.firstIndex(of: "="), isName(Substring(String(text[..<equals])))
        else {
            return nil
        }
        return WikiTemplate.fold(String(text[..<equals]).trimmingCharacters(in: .whitespaces))
    }

    /// Makes a template from its parts.
    ///
    /// - Parameters:
    ///   - parts: The name, then each parameter.
    ///   - start: Where it starts.
    ///   - depth: How many templates enclose it.
    /// - Returns: The template, its outermost one named later.
    private static func template(parts: [String], start: Int, depth: Int) -> WikiTemplate {
        var positional: [String] = []
        var named: [String: String] = [:]
        for part in parts.dropFirst() {
            if let equals = part.firstIndex(of: "="), isName(part[..<equals]) {
                let name = part[..<equals].trimmingCharacters(in: .whitespacesAndNewlines)
                let value = part[part.index(after: equals)...]
                named[name.lowercased()] = value.trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                positional.append(part)
            }
        }
        return WikiTemplate(
            name: (parts.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            positional: positional,
            named: named,
            start: start,
            depth: depth,
            outermost: nil
        )
    }

    /// Whether text before an equals sign is a parameter's name: letters, digits, spaces,
    /// hyphens, and underscores.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for a name.
    private static func isName(_ text: Substring) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        return !trimmed.isEmpty
            && trimmed.allSatisfy { $0.isLetter || $0.isNumber || " -_".contains($0) }
    }

    /// Splits a template's inside at the bars that no inner template or link encloses.
    ///
    /// - Parameter inside: The characters between `{{` and `}}`.
    /// - Returns: The name, then each parameter.
    internal static func arguments(of inside: [Character]) -> [String] {
        var parts: [String] = []
        var current = ""
        var braces = 0
        var brackets = 0
        var index = 0
        while index < inside.count {
            let character = inside[index]
            let next = index + 1 < inside.count ? inside[index + 1] : nil
            switch (character, next) {
            case ("{", "{"), ("}", "}"), ("[", "["), ("]", "]"):
                braces += character == "{" ? 1 : character == "}" ? -1 : 0
                brackets += character == "[" ? 1 : character == "]" ? -1 : 0
                current.append(character)
                current.append(character)
                index += doubledMarkLength
                continue

            case ("|", _) where braces == 0 && brackets == 0:
                parts.append(current)
                current = ""

            default:
                current.append(character)
            }
            index += 1
        }
        parts.append(current)
        return parts
    }

    /// Every bold term of the text, in order: text between `'''` marks on one line, where five
    /// marks count as bold and italic together.
    ///
    /// - Parameter characters: The text's characters.
    /// - Returns: The bold terms, as written, with the italic marks left in.
    internal static func boldTerms(in characters: [Character]) -> [BoldTerm] {
        var terms: [BoldTerm] = []
        var index = 0
        var openAt: Int?
        while index < characters.count {
            if characters[index] == "\n" {
                openAt = nil
                index += 1
                continue
            }
            guard characters[index] == "'" else {
                index += 1
                continue
            }
            var run = 0
            while index + run < characters.count, characters[index + run] == "'" {
                run += 1
            }
            if run == boldMark.count || run == boldItalicLength {
                if let start = openAt {
                    let text = String(characters[start..<index])
                    terms.append(BoldTerm(text: text, end: index + run))
                    openAt = nil
                } else {
                    openAt = index + run
                }
            }
            index += run
        }
        return terms
    }
}
