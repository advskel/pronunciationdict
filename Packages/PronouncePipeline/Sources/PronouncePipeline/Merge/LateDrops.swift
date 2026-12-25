import PronounceKit

/// The rows of the drop list that name a Chinese name, applied to the finished entries (REQ-MRG-10,
/// REQ-MRG-14, D-487).
///
/// They come after the review and not before the sounds are joined: the review's answers know a
/// spelling by its sounds as they were, another thing with the letters keeps its sound (the brand
/// *GE* beside the name *Ge*), and a name left with none has the sound of the pinyin table.
internal struct LateDrops {
    /// The drop list's path, for messages.
    private let file: String

    /// The rows, by the spelling, kind, and context of the entry each names.
    private let rows: [ExactText: [DropRow]]

    /// What was removed, in the order of the entries.
    internal private(set) var dropped: [DroppedPronunciation] = []

    /// The first row that has removed nothing.
    internal var firstUnused: DropRow? {
        let used = Set(dropped.map(\.row.line))
        return rows.values.joined().filter { !used.contains($0.line) }.min { $0.line < $1.line }
    }

    /// Takes the rows of a list that name a Chinese name.
    ///
    /// - Parameters:
    ///   - list: The drop list.
    ///   - names: The merge keys of the names with a Chinese form.
    internal init(_ list: DropList, names: Set<String>) {
        file = list.file
        let late = list.rows.filter { Self.isLate($0, names: names) }
        rows = Dictionary(grouping: late) { Self.key($0.spelling, $0.kind, $0.context) }
    }

    /// The merge keys of the spellings that records give a Chinese form, since a form joins a name
    /// by its merge key (*Xùdōng*, *Xudong*).
    ///
    /// - Parameter records: Every source's records.
    /// - Returns: The merge keys.
    internal static func names(in records: [SourcedRecord]) -> Set<String> {
        let chinese = records.filter { sourced in
            sourced.isNativeForm
                && sourced.record.pronunciations.contains { sound in
                    sound.language.code == PipelineConstants.chineseLanguage
                }
        }
        return Set(chinese.map { SpellingKeys.mergeKey($0.record.spelling) })
    }

    /// Whether a row waits for the finished entries.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - names: The merge keys of the names with a Chinese form.
    /// - Returns: True for a row without a context whose spelling is one of them.
    internal static func isLate(_ row: DropRow, names: Set<String>) -> Bool {
        row.context.isEmpty && names.contains(SpellingKeys.mergeKey(row.spelling))
    }

    /// An entry's identity as a row writes it.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    /// - Returns: The three as one text.
    private static func key(_ spelling: String, _ kind: EntryKind, _ context: String) -> ExactText {
        ExactText([spelling, kind.code, context].joined(separator: "\t"))
    }

    /// The rows of the list that do not wait.
    ///
    /// - Parameter list: The drop list.
    /// - Returns: The list without the rows taken here.
    internal func rest(of list: DropList) -> DropList {
        let late = Set(rows.values.joined().map(\.line))
        return DropList(file: list.file, rows: list.rows.filter { !late.contains($0.line) })
    }

    /// The pronunciations an entry keeps.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: Its pronunciations without those that a row names; all of them without a row.
    /// - Throws: `PipelineError.invalidRecord` for a row whose source does not give the entry its
    ///   sound.
    internal mutating func kept(of entry: Entry) throws(PipelineError) -> [Pronunciation] {
        var kept = entry.pronunciations
        guard !rows.isEmpty else {
            return kept
        }
        for row in rows[Self.key(entry.spelling, entry.kind, entry.context), default: []] {
            let gone = kept.filter { sound in
                guard let own = sound.americanIPA, let wrong = try? AmericanIPA(row.ipa) else {
                    return false
                }
                return own.isSameSound(as: wrong)
            }
            guard gone.contains(where: { $0.sources.contains(row.source) }) else {
                throw .invalidRecord(
                    file: file,
                    line: row.line,
                    reason: "\(row.source.rawValue) does not give \(row.spelling) \(row.ipa)"
                )
            }
            kept.removeAll(where: gone.contains)
            dropped.append(
                DroppedPronunciation(
                    row: row,
                    sources: gone.flatMap(\.sources),
                    texts: gone.map(\.ipa),
                    leftNothing: !kept.contains(where: \.language.isAmericanEnglish)
                ))
        }
        return kept
    }
}
