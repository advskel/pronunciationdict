import Foundation

/// What a page of Wikipedia says in the evidence about a description (REQ-REV-8).
extension WikipediaPage {
    /// The first characters of a line that is no sentence of the text: a list, a table, a heading,
    /// or a mark left by a template.
    private static let otherMarks: Set<Character> = [
        "*", "#", ":", ";", "|", "!", "{", "}", "=", "_", "]", "[",
    ]

    /// The fewest characters of a paragraph; a shorter line is a rest of a template.
    private static let shortestParagraph = 25

    /// The name spaces of a link that shows a picture.
    private static let pictures = ["[[File:", "[[Image:", "[[file:", "[[image:"]

    /// The heading after which a page of meanings names only other pages.
    private static let seeAlso = "see also"

    /// The mark of a list's item.
    private static let item: Character = "*"

    /// The mark of a heading.
    private static let heading: Character = "="

    /// The start of the article: its first paragraph.
    internal var opening: String {
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            // A link may begin a sentence, two brackets, but not one.
            guard let first = trimmed.first,
                !Self.otherMarks.contains(first) || trimmed.hasPrefix("[[")
            else {
                continue
            }
            let text = WikipediaText.reading(trimmed)
            if text.count >= Self.shortestParagraph {
                return text
            }
        }
        return ""
    }

    /// The meanings a page of several meanings lists, in its order.
    internal var meanings: [String] {
        var found: [String] = []
        for line in lines {
            if line.first == Self.heading,
                line.lowercased().contains(Self.seeAlso)
            {
                break
            }
            guard line.first == Self.item else {
                continue
            }
            let text = WikipediaText.reading(
                line.trimmingCharacters(in: CharacterSet(charactersIn: "* \t")))
            if !text.isEmpty {
                found.append(text)
            }
        }
        return found
    }

    /// The wikitext's lines without templates and pictures.
    private var lines: [Substring] {
        Self.withoutPictures(WikipediaText.withoutTemplates(lead))
            .split(separator: "\n")
    }

    /// Wikitext without the links that show a picture, their captions included.
    ///
    /// - Parameter text: The wikitext.
    /// - Returns: The rest.
    private static func withoutPictures(_ text: String) -> String {
        guard pictures.contains(where: text.contains) else {
            return text
        }
        var result = ""
        var rest = text[...]
        while let start = pictures.compactMap({ rest.range(of: $0)?.lowerBound }).min() {
            result += rest[..<start]
            rest = rest[start...]
            var depth = 0
            var index = rest.startIndex
            repeat {
                if rest[index...].hasPrefix("[[") {
                    depth += 1
                    index = rest.index(index, offsetBy: "[[".count)
                } else if rest[index...].hasPrefix("]]") {
                    depth -= 1
                    index = rest.index(index, offsetBy: "]]".count)
                } else {
                    index = rest.index(after: index)
                }
            } while depth > 0 && index < rest.endIndex
            rest = rest[index...]
        }
        return result + rest
    }
}
