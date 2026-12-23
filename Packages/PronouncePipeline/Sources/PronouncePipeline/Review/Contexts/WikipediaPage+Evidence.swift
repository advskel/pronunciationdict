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
        // The first round has the text before the first heading alone, the second the whole.
        for line in Self.lines(
            of: lead.firstRange(of: "\n==").map { lead[..<$0.lowerBound] } ?? lead[...])
        {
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
    internal var meanings: [WikipediaMeaning] {
        var found: [WikipediaMeaning] = []
        for line in Self.lines(of: lead[...]) {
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
                found.append(WikipediaMeaning(text: text, title: Self.linked(by: line)))
            }
        }
        return found
    }

    /// The wikitext's lines without templates and pictures.
    ///
    /// - Parameter text: The wikitext.
    /// - Returns: The lines.
    private static func lines(of text: Substring) -> [Substring] {
        withoutPictures(WikipediaText.withoutTemplates(String(text))).split(separator: "\n")
    }

    /// The article an item of a list names: the first its line links to.
    ///
    /// - Parameter line: The line's wikitext.
    /// - Returns: The article's title, or nil when the line links to none.
    private static func linked(by line: Substring) -> String? {
        line.firstMatch(of: #/\[\[([^|\]#]+)/#).flatMap { match in
            WikipediaEvidence.title(
                of: match.output.1.trimmingCharacters(in: .whitespaces)
                    .replacing("_", with: " "))
        }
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

    /// The paragraphs and list items after the article's start that say the most about something,
    /// each cut around the words that say it (REQ-REV-8, D-449).
    ///
    /// - Parameters:
    ///   - words: The words looked for, by their first letters.
    ///   - name: What must be named in them; nil when anything may be.
    ///   - most: How many to give at most.
    /// - Returns: The passages, the one that shares the most words first.
    internal func passages(about words: Set<String>, naming name: String?, most: Int) -> [String] {
        let start = opening
        let named = name?.lowercased()
        let marks = CharacterSet(charactersIn: "*:;# \t")
        var found: [(shared: Int, text: String)] = []
        // Line by line, since an article is long and few of its lines are wanted: a template of
        // several lines, such as an infobox, begins each with a mark that is passed over.
        for line in lead.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: marks)
            guard let first = trimmed.first,
                !Self.otherMarks.contains(first) || trimmed.hasPrefix("[["),
                !Self.pictures.contains(where: trimmed.hasPrefix)
            else {
                continue
            }
            let small = trimmed.lowercased()
            guard named.map(small.contains) != false,
                words.contains(where: small.contains)
            else {
                continue
            }
            let text = WikipediaText.reading(WikipediaText.withoutTemplates(trimmed))
            let shared = ContentWords.of(text).intersection(words).count
            if shared > 0, text != start {
                found.append((shared, EvidencePiece.window(of: text, on: words)))
            }
        }
        return found.enumerated()
            .sorted { ($1.element.shared, $0.offset) < ($0.element.shared, $1.offset) }
            .prefix(most)
            .map(\.element.text)
    }
}
