@testable import PronouncePipeline

/// Small evaluation sets and a stub engine for the evaluation's tests (`08` §3).
internal enum EvaluationFixture {
    /// Two sources that D-287 accepts.
    internal static let sources = """
        "sources": [{"name": "Merriam-Webster", "link": "https://www.merriam-webster.com/x", \
        "says": "ˈpē-ˌba-dē", "checked": "2026-12-18"}, {"name": "MassDOT", \
        "link": "https://www.mass.gov/guide.pdf", "says": "PEA-buh-dee", "checked": "2026-12-18"}]
        """

    /// The item *Peabody*, a Massachusetts place.
    internal static let peabody = line(
        "Peabody",
        kind: "place",
        context: "Peabody, Massachusetts",
        prons: [pron("ˈpibədi", tags: [], label: "local")],
        category: "massachusetts-place"
    )

    /// The item *lead*, a same-spelling word.
    internal static let lead = line(
        "lead",
        prons: [pron("lid", tags: ["verb"], label: nil), pron("lɛd", tags: ["noun"], label: nil)],
        category: "same-spelling"
    )

    /// One line of an evaluation set: a word with no context and no more fields.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - prons: The pronunciations' JSON objects.
    ///   - category: The category's code.
    /// - Returns: The line.
    internal static func line(_ spelling: String, prons: [String], category: String) -> String {
        line(spelling, prons: prons, category: category, extra: "")
    }

    /// One line of an evaluation set: a word with no context, or for a fictional name (D-403)
    /// a `fiction` entry with a series.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - prons: The pronunciations' JSON objects.
    ///   - category: The category's code.
    ///   - extra: More fields, each with its leading comma.
    /// - Returns: The line.
    internal static func line(
        _ spelling: String,
        prons: [String],
        category: String,
        extra: String
    ) -> String {
        let isFiction = category == EvaluationCategory.fictionalName.rawValue
        return body(
            head: head(
                spelling, kind: isFiction ? "fiction" : "word", context: isFiction ? "Dune" : ""),
            prons: prons,
            category: category,
            extra: extra
        )
    }

    /// One line of an evaluation set with no more fields.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind's code.
    ///   - context: The context, empty for none.
    ///   - prons: The pronunciations' JSON objects.
    ///   - category: The category's code.
    /// - Returns: The line.
    internal static func line(
        _ spelling: String,
        kind: String,
        context: String,
        prons: [String],
        category: String
    ) -> String {
        body(
            head: head(spelling, kind: kind, context: context),
            prons: prons,
            category: category,
            extra: ""
        )
    }

    /// The start of a line: its spelling, kind, and context fields.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind's code.
    ///   - context: The context, empty for none.
    /// - Returns: The fields, without the opening brace.
    private static func head(_ spelling: String, kind: String, context: String) -> String {
        let contextField = context.isEmpty ? "" : #", "context": "\#(context)""#
        return #""spelling": "\#(spelling)", "kind": "\#(kind)"\#(contextField), "#
    }

    /// A whole line from its start.
    ///
    /// - Parameters:
    ///   - head: The spelling, kind, and context fields.
    ///   - prons: The pronunciations' JSON objects.
    ///   - category: The category's code.
    ///   - extra: More fields, each with its leading comma.
    /// - Returns: The line.
    private static func body(
        head: String,
        prons: [String],
        category: String,
        extra: String
    ) -> String {
        "{" + head
            + #""prons": [\#(prons.joined(separator: ", "))], "category": "\#(category)", "#
            + #""chosen": {"half": "misleading", "why": "the spelling misleads"}, "#
            + sources + extra + "}"
    }

    /// An `en-US` pronunciation's JSON object with no tags and no label.
    ///
    /// - Parameter ipa: The IPA.
    /// - Returns: The object.
    internal static func pron(_ ipa: String) -> String {
        pron(ipa, tags: [], label: nil)
    }

    /// An `en-US` pronunciation's JSON object.
    ///
    /// - Parameters:
    ///   - ipa: The IPA.
    ///   - tags: Its tags' codes.
    ///   - label: Its label's code, if any.
    /// - Returns: The object.
    internal static func pron(_ ipa: String, tags: [String], label: String?) -> String {
        let tagList = tags.map { "\"\($0)\"" }.joined(separator: ", ")
        let labelField = label.map { #", "label": "\#($0)""# } ?? ""
        return #"{"ipa": "\#(ipa)", "lang": "en-US"\#(labelField), "tags": [\#(tagList)]}"#
    }

    /// Reads a set's lines.
    ///
    /// - Parameter lines: The lines.
    /// - Returns: The items.
    /// - Throws: `PipelineError` for a line that cannot be read.
    internal static func items(_ lines: [String]) throws -> [EvaluationItem] {
        try EvaluationSet.items(from: lines.joined(separator: "\n"), file: "set")
    }
}
