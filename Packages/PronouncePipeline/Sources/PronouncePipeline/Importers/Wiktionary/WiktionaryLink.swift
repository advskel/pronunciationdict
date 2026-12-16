import Foundation

/// A "borrowed from" link of a Wiktionary entry: the source word's language and spelling, and
/// the romanizations the links give it (D-148).
internal struct WiktionaryLink: Hashable, Sendable {
    /// The word a template writes when it leaves the source word out.
    private static let leftOut = "-"

    /// What separates the language from the word in a link template.
    private static let languageSeparator: Character = ":"

    /// What starts an inline modifier.
    private static let modifierStart: Character = "<"

    /// What ends an inline modifier.
    private static let modifierEnd: Character = ">"

    /// The source language's code as the link writes it, such as `it` or `es-MX`.
    internal let language: String

    /// The source word as the link writes it.
    internal let word: String

    /// The romanizations the entry's links give the source word.
    internal let romanizations: [String]

    /// The first borrowing link among an entry's etymology templates.
    ///
    /// Both the borrowing templates and the link templates with a borrowing keyword count. The
    /// romanizations are those of every link of the entry to the same language whose word is the
    /// same or left out.
    ///
    /// - Parameter templates: The entry's etymology templates, in order.
    /// - Returns: The link, or nil when the entry has none that names its word.
    internal static func first(in templates: [WiktionaryTemplate]) -> Self? {
        let links = templates.compactMap(parts)
        guard let firstLink = links.first(where: { $0.word != nil }),
            let linkWord = firstLink.word
        else {
            return nil
        }
        let given =
            links
            .filter { link in
                link.language == firstLink.language && (link.word == nil || link.word == linkWord)
            }
            .compactMap(\.romanization)
        return Self(language: firstLink.language, word: linkWord, romanizations: given)
    }

    /// Reads one template as a borrowing link.
    ///
    /// - Parameter template: The template.
    /// - Returns: Its language, its word (nil when left out), and its romanization, or nil when
    ///   it is not a borrowing link.
    private static func parts(of template: WiktionaryTemplate) -> WiktionaryLinkParts? {
        if WiktionaryTags.borrowingTemplates.contains(template.name) {
            guard let code = template.args[WiktionaryTags.languageArgument] else {
                return nil
            }
            let raw = template.args[WiktionaryTags.wordArgument] ?? ""
            let cleanedWord = cleaned(raw)
            let romanization =
                template.args[WiktionaryTags.romanizationArgument] ?? inlineRomanization(raw)
            return WiktionaryLinkParts(
                language: code,
                word: cleanedWord.isEmpty || cleanedWord == leftOut ? nil : cleanedWord,
                romanization: romanization
            )
        }
        guard WiktionaryTags.linkTemplates.contains(template.name),
            let spec = borrowedSpec(in: template),
            let colon = spec.firstIndex(of: languageSeparator)
        else {
            return nil
        }
        let raw = String(spec[spec.index(after: colon)...])
        let cleanedWord = cleaned(raw)
        let code = String(spec[..<colon])
        guard !code.isEmpty else {
            return nil
        }
        return WiktionaryLinkParts(
            language: code,
            word: cleanedWord.isEmpty ? nil : cleanedWord,
            romanization: inlineRomanization(raw)
        )
    }

    /// The "language:word" a link template gives after its first borrowing keyword, wherever
    /// the keyword stands among the positional arguments (R2-29, D-148).
    ///
    /// - Parameter template: The link template.
    /// - Returns: The argument after the keyword, or nil when the template has no borrowing.
    private static func borrowedSpec(in template: WiktionaryTemplate) -> String? {
        var position = WiktionaryTags.firstKeywordArgument
        while let argument = template.args[String(position)] {
            if WiktionaryTags.borrowingKeywords.contains(argument) {
                return template.args[String(position + 1)]
            }
            position += 1
        }
        return nil
    }

    /// A word with its inline modifiers and link brackets removed.
    ///
    /// - Parameter raw: The word as the template writes it.
    /// - Returns: The word.
    private static func cleaned(_ raw: String) -> String {
        let unmodified = raw.prefix { $0 != modifierStart }
        return
            unmodified
            .replacing("[[", with: "")
            .replacing("]]", with: "")
            .trimmingCharacters(in: .whitespaces)
    }

    /// The romanization an inline modifier gives, as in `ja:寿司<tr:sushi>`.
    ///
    /// - Parameter raw: The word as the template writes it.
    /// - Returns: The romanization, or nil when there is none.
    private static func inlineRomanization(_ raw: String) -> String? {
        guard let range = raw.range(of: WiktionaryTags.romanizationModifier) else {
            return nil
        }
        let rest = raw[range.upperBound...]
        return rest.firstIndex(of: modifierEnd).map { String(rest[..<$0]) }
    }
}
