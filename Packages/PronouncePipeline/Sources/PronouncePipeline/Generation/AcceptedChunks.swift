import Foundation
import PronounceKit

/// The accepted chunks in `data/generated/`: only the files named `<list>-<number>.jsonl`,
/// never the log or the instructions (REQ-GEN-5, D-323).
internal struct AcceptedChunks {
    /// Each accepted chunk's name and records, in list order, then by number.
    internal let chunks: [(name: ChunkName, records: [Record])]

    /// Every record, chunk by chunk.
    internal var records: [Record] { chunks.flatMap(\.records) }

    /// The search key of every spelling answered, in any list (REQ-GEN-6, D-323).
    internal var answeredKeys: Set<String> {
        Set(records.map { SpellingKeys.searchKey($0.spelling) })
    }

    /// The search key of every spelling answered as a `name`, in any list (REQ-GEN-1, D-470).
    internal var nameKeys: Set<String> {
        Set(records.filter { $0.kind == .name }.map { SpellingKeys.searchKey($0.spelling) })
    }

    /// The match of every record answered (D-318).
    internal var answeredMatches: Set<GapMatch> {
        Set(records.map { GapMatch(key: SpellingKeys.searchKey($0.spelling), context: $0.context) })
    }

    /// Reads the accepted chunks.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The chunks; none when the folder holds none.
    /// - Throws: `PipelineError.invalidRecord` for a line that breaks a rule of the record
    ///   format, or `PipelineError.unreadableFile` for a file that is not UTF-8.
    internal static func read(root: URL) throws(PipelineError) -> Self {
        let folder = root.appendingPathComponent(PipelineConstants.generatedFolder)
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        var named: [(name: ChunkName, file: String)] = []
        for file in files where file.hasSuffix("." + PipelineConstants.recordsExtension) {
            let stem = String(file.dropLast(PipelineConstants.recordsExtension.count + 1))
            if let name = ChunkName(stem) {
                named.append((name, file))
            }
        }
        let order = GapList.ordered
        named.sort { first, second in
            let firstList = order.firstIndex(of: first.name.list) ?? 0
            let secondList = order.firstIndex(of: second.name.list) ?? 0
            return (firstList, first.name.number) < (secondList, second.name.number)
        }
        var loaded: [(name: ChunkName, records: [Record])] = []
        for (name, file) in named {
            let path = "\(PipelineConstants.generatedFolder)/\(file)"
            guard
                let data = FileManager.default.contents(
                    atPath: folder.appendingPathComponent(file).path),
                let text = String(data: data, encoding: .utf8)
            else {
                throw .unreadableFile(file: path, reason: "not UTF-8")
            }
            loaded.append(
                (
                    name,
                    try RecordFileReader.records(from: text, file: path, isFromOverrideList: false)
                )
            )
        }
        return Self(chunks: loaded)
    }

    /// The spellings that a list's answers give.
    ///
    /// - Parameter list: The list.
    /// - Returns: Its answers' spellings.
    internal func spellings(answeredBy list: GapList) -> [String] {
        chunks.filter { $0.name.list == list }.flatMap(\.records).map(\.spelling)
    }

    /// The search keys only one list's answers give (REQ-IDX-5, D-446).
    ///
    /// - Parameter list: The list.
    /// - Returns: The keys of its answers' spellings that no other list answers.
    internal func keys(answeredOnlyBy list: GapList) -> Set<String> {
        var own: Set<String> = []
        var others: Set<String> = []
        for chunk in chunks {
            let answered = chunk.records.map { SpellingKeys.searchKey($0.spelling) }
            if chunk.name.list == list {
                own.formUnion(answered)
            } else {
                others.formUnion(answered)
            }
        }
        return own.subtracting(others)
    }

    /// The highest number accepted in a list.
    ///
    /// - Parameter list: The list.
    /// - Returns: The number, 0 when none is accepted.
    internal func highestNumber(in list: GapList) -> Int {
        chunks.filter { $0.name.list == list }.map(\.name.number).max() ?? 0
    }
}
