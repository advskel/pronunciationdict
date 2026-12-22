import Foundation
import PronounceKit

/// Reads and checks the evaluation set, `data/eval/testset.jsonl` (REQ-EVAL-1, D-287 to D-289).
///
/// Each line is a record of `04` §2 with four more fields: `category` (P-EVAL-2), `chosen`
/// (`half` and `why`, D-288), `sources` (D-287), and, for a loanword, `original_sources`. The
/// extra fields are taken off and the rest read by the record reader, so the record rules hold
/// (REQ-REC-1 to REQ-REC-3).
internal enum EvaluationSet {
    /// The field of the category.
    private static let categoryField = "category"

    /// The field of why the item was chosen.
    private static let chosenField = "chosen"

    /// The field of the `en-US` pronunciations' sources.
    private static let sourcesField = "sources"

    /// The field of the original's sources.
    private static let originalSourcesField = "original_sources"

    /// How many fields a source has: name, link, says, and checked (D-287).
    private static let sourceFields = 4

    /// How a checked date is written: YYYY-MM-DD.
    private static let dateShape = "0000-00-00"

    /// Reads the repository's evaluation set.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: Its items, in order.
    /// - Throws: `PipelineError.missingInput` when the file is missing, and `.invalidRecord`
    ///   for a line that cannot be read.
    internal static func read(root: URL) throws(PipelineError) -> [EvaluationItem] {
        let path = PipelineConstants.evaluationSetPath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return try items(from: text, file: path)
    }

    /// Reads the items of a set's text.
    ///
    /// - Parameters:
    ///   - text: The file's text, one item a line.
    ///   - file: The file's path, for errors.
    /// - Returns: The items, in order.
    /// - Throws: `PipelineError.invalidRecord` for the first line that cannot be read.
    internal static func items(from text: String, file: String) throws(PipelineError)
        -> [EvaluationItem]
    {
        var items: [EvaluationItem] = []
        let lines = text.split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" }
        for (index, line) in lines.enumerated() where !line.allSatisfy(\.isWhitespace) {
            do {
                items.append(try item(from: String(line)))
            } catch {
                throw .invalidRecord(file: file, line: index + 1, reason: error.reason)
            }
        }
        return items
    }

    /// Reads one line.
    ///
    /// - Parameter line: The line.
    /// - Returns: The item.
    /// - Throws: `EvaluationLineError` naming what is wrong.
    private static func item(from line: String) throws(EvaluationLineError) -> EvaluationItem {
        guard
            var object = (try? JSONSerialization.jsonObject(with: Data(line.utf8)))
                as? [String: Any]
        else {
            throw EvaluationLineError(reason: "not one JSON object")
        }
        guard let code = object.removeValue(forKey: categoryField) as? String,
            let category = EvaluationCategory(rawValue: code)
        else {
            throw EvaluationLineError(reason: "no known category")
        }
        guard let chosen = object.removeValue(forKey: chosenField) as? [String: Any],
            let halfCode = chosen["half"] as? String, let half = EvaluationHalf(code: halfCode),
            let why = chosen["why"] as? String
        else {
            throw EvaluationLineError(
                reason: "chosen needs a half (misleading or list) and why (D-288)")
        }
        let sources = try sourceList(object.removeValue(forKey: sourcesField), field: sourcesField)
        let originals = try sourceList(
            object.removeValue(forKey: originalSourcesField) ?? [Any](),
            field: originalSourcesField)
        guard
            let data = try? JSONSerialization.data(
                withJSONObject: object, options: [.withoutEscapingSlashes]),
            let rest = String(data: data, encoding: .utf8)
        else {
            throw EvaluationLineError(reason: "not one JSON object")
        }
        let record: Record
        do {
            record = try RecordReader.read(rest)
        } catch {
            throw EvaluationLineError(reason: "\(error)")
        }
        return EvaluationItem(
            record: record,
            category: category,
            half: half,
            why: why,
            sources: sources,
            originalSources: originals
        )
    }

    /// Reads a list of sources.
    ///
    /// - Parameters:
    ///   - value: The field's value.
    ///   - field: The field's name, for errors.
    /// - Returns: The sources.
    /// - Throws: `EvaluationLineError` when it is not a list of sources with all four fields.
    private static func sourceList(_ value: Any?, field: String) throws(EvaluationLineError)
        -> [EvaluationSource]
    {
        guard let list = value as? [[String: Any]] else {
            throw EvaluationLineError(reason: "\(field) is not a list of sources")
        }
        var sources: [EvaluationSource] = []
        for entry in list {
            guard let name = entry["name"] as? String, let link = entry["link"] as? String,
                let says = entry["says"] as? String, let checked = entry["checked"] as? String,
                entry.count == sourceFields
            else {
                throw EvaluationLineError(
                    reason: "a source of \(field) needs name, link, says, and checked")
            }
            sources.append(EvaluationSource(name: name, link: link, says: says, checked: checked))
        }
        return sources
    }

    /// What breaks the set's rules (P-EVAL-1, P-EVAL-2, D-287 to D-289), one line each.
    ///
    /// - Parameter items: The set.
    /// - Returns: The problems; none for a valid set.
    internal static func problems(_ items: [EvaluationItem]) -> [String] {
        var problems: [String] = []
        if items.count < PipelineConstants.smallestEvaluationSet {
            problems.append(
                "P-EVAL-1: \(items.count) items, fewer than "
                    + "\(PipelineConstants.smallestEvaluationSet)")
        }
        for (category, floor) in PipelineConstants.evaluationFloors {
            let count = items.count { $0.category == category }
            if count < floor {
                problems.append(
                    "P-EVAL-2: \(count) \(category.rawValue) items, fewer than \(floor)")
            }
        }
        var seen: Set<EvaluationKey> = []
        for item in items {
            let name = "\(item.record.spelling) (\(item.category.rawValue))"
            if !seen.insert(item.key).inserted {
                problems.append("\(name): another item has the same spelling, kind, and context")
            }
            problems += itemProblems(item).map { "\(name): \($0)" }
        }
        return problems
    }

    /// What breaks the rules for one item.
    ///
    /// - Parameter item: The item.
    /// - Returns: The problems.
    private static func itemProblems(_ item: EvaluationItem) -> [String] {
        var problems: [String] = []
        let american = item.record.pronunciations.filter(\.language.isAmericanEnglish)
        if item.accepted.isEmpty || item.accepted.count != american.count {
            problems.append("REQ-EVAL-1: needs valid en-US pronunciations")
        }
        if item.why.allSatisfy(\.isWhitespace) {
            problems.append("D-288: says not why it was chosen")
        }
        problems += sourceProblems(
            item.sources, fewest: PipelineConstants.evaluationSources, field: "sources")
        let hasOriginal = item.record.pronunciations.contains { !$0.language.isAmericanEnglish }
        if hasOriginal || item.category == .loanword {
            if !hasOriginal {
                problems.append("REQ-EVAL-1: a loanword needs its original pronunciation")
            }
            problems += sourceProblems(
                item.originalSources,
                fewest: PipelineConstants.evaluationOriginalSources,
                field: "original_sources"
            )
        } else if !item.originalSources.isEmpty {
            problems.append("D-287: original_sources without an original pronunciation")
        }
        if item.category == .fictionalName, item.record.kind != .fiction {
            problems.append("D-403: a fictional name is fiction, with its series as its context")
        }
        if item.category == .sameSpelling {
            let untagged = american.contains(where: \.tags.isEmpty)
            if item.record.kind != .word
                || american.count < PipelineConstants.sameSpellingPronunciations || untagged
            {
                problems.append(
                    "D-289: a same-spelling item is a word with two or more pronunciations, "
                        + "each tagged with its meaning")
            }
        }
        return problems
    }

    /// What breaks D-287's rules for a list of sources.
    ///
    /// - Parameters:
    ///   - sources: The sources.
    ///   - fewest: How many there must be.
    ///   - field: The field's name, for the message.
    /// - Returns: The problems.
    private static func sourceProblems(_ sources: [EvaluationSource], fewest: Int, field: String)
        -> [String]
    {
        var problems: [String] = []
        if Set(sources.map(\.name)).count < fewest || sources.count < fewest {
            problems.append("D-287: \(field) needs \(fewest) different sources")
        }
        for source in sources {
            if !source.link.hasPrefix(PipelineConstants.overrideLinkPrefix) {
                problems.append("D-287: \(source.name)'s link is not https")
            }
            if isDictionarySource(source.link) {
                problems.append("D-287: \(source.name) is one of the dictionary's own sources")
            }
            if source.says.allSatisfy(\.isWhitespace) {
                problems.append("D-287: \(source.name) says nothing")
            }
            if !isDate(source.checked) {
                problems.append("D-287: \(source.name)'s date is not YYYY-MM-DD")
            }
        }
        return problems
    }

    /// Whether a text is a date written YYYY-MM-DD.
    ///
    /// - Parameter text: The text.
    /// - Returns: True when it has that shape.
    private static func isDate(_ text: String) -> Bool {
        text.count == dateShape.count
            && zip(text, dateShape).allSatisfy { char, shape in
                shape == "0" ? char.isASCII && char.isNumber : char == shape
            }
    }

    /// Whether a link is on one of the dictionary's own sources' sites (D-287).
    ///
    /// - Parameter link: The link.
    /// - Returns: True when it is.
    internal static func isDictionarySource(_ link: String) -> Bool {
        guard let url = URL(string: link), let host = url.host()?.lowercased() else {
            return false
        }
        let place = host + url.path()
        return PipelineConstants.dictionarySourceSites.contains { site in
            let siteHost = String(site.prefix { $0 != "/" })
            let onHost = host == siteHost || host.hasSuffix("." + siteHost)
            return onHost && (site == siteHost || place.contains(site))
        }
    }
}
