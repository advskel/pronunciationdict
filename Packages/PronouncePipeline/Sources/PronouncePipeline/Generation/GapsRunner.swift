import Foundation
import PronounceKit
import PronounceStore

/// Runs `gaps` (`05` §1, `08` §2): lists what the dictionary lacks, in chunk files of P-GEN-2
/// lines with P-GEN-3 hidden canaries, under `data/work/gaps/` (REQ-GEN-1, REQ-GEN-2,
/// REQ-GEN-6, D-313 to D-319, D-323, D-324, D-352, D-446).
///
/// It works offline, from the last build, `data/raw/`, the accepted chunks, and the file of
/// headwords it is given (REQ-PIPE-1).
internal struct GapsRunner {
    /// The chunks waiting in `data/work/gaps/`.
    private struct Waiting {
        /// A line for each chunk, to print.
        internal let output: [String]

        /// Every waiting chunk's lines.
        internal let lines: [GapLine]

        /// Each list's highest waiting number.
        internal let numbers: [GapList: Int]
    }

    /// The repository's folder.
    internal let root: URL

    /// The dictionary to read, by default the last build.
    internal var dictionary: URL?

    /// The file of headwords, outside the repository; without it that list is empty (D-446).
    internal var headwords: URL?

    /// What a run prints when the lists it read have no more gaps: without the file of headwords
    /// it cannot say that none is left there (D-446).
    private var endLines: [String] {
        guard headwords == nil else {
            return ["No gaps are left in the lists of P-GEN-5."]
        }
        return [
            "The list headwords was not read: its file is given with --headwords (D-446).",
            "No gaps are left in the other lists of P-GEN-5.",
        ]
    }

    /// Picks a chunk's canaries by its seed (REQ-GEN-2, D-319).
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - lines: The chunk's lines.
    ///   - pools: What to pick from.
    /// - Returns: P-GEN-3 canaries, those the list wants first among them (D-423).
    /// - Throws: `PipelineError.badChunk` when the pool cannot give P-GEN-3 canaries not asked
    ///   in the chunk.
    internal static func canaries(
        for name: ChunkName, lines: [GapLine], from pools: CanaryPools
    ) throws(PipelineError) -> [Canary] {
        guard !pools.all.isEmpty else {
            throw .badChunk("No entry of the kind of \(name) can be a canary (D-319).")
        }
        var seed = ChunkSeed(name: name)
        let asked = Set(lines.map(\.match))
        var picked: [Canary] = []
        var seen: Set<GapMatch> = []
        let shuffled = pools.all.shuffled(using: &seed)
        let wanted = pools.first.filter { !asked.contains($0.line.match) }
            .shuffled(using: &seed)
            .prefix(pools.firstCount)
        for canary in wanted + shuffled
        where !asked.contains(canary.line.match) && seen.insert(canary.line.match).inserted {
            picked.append(canary)
            if picked.count == PipelineConstants.canariesPerChunk {
                break
            }
        }
        // REQ-GEN-2, P-GEN-3: every chunk has its full number of canaries, which P-GEN-4 needs.
        guard picked.count == PipelineConstants.canariesPerChunk else {
            throw .badChunk(
                "Only \(picked.count) entries of the kind of \(name) can be its canaries, fewer "
                    + "than P-GEN-3's \(PipelineConstants.canariesPerChunk) (REQ-GEN-2, D-319).")
        }
        return picked
    }

    /// Places the canaries among a chunk's lines by its seed (REQ-GEN-2, D-319).
    ///
    /// - Parameters:
    ///   - canaries: The canaries' lines.
    ///   - lines: The chunk's lines.
    ///   - name: The chunk's name.
    /// - Returns: The lines with the canaries among them.
    internal static func placing(_ canaries: [GapLine], among lines: [GapLine], name: ChunkName)
        -> [GapLine]
    {
        // A new seed of the same name, its first number skipped: the places repeat numbers the
        // pick drew, and both stay fixed by the name.
        var seed = ChunkSeed(name: name)
        _ = seed.next()
        var mixed = lines
        for canary in canaries {
            mixed.insert(canary, at: Int.random(in: 0...mixed.count, using: &seed))
        }
        return mixed
    }

    /// Opens the last build to read entries by key.
    ///
    /// - Parameter url: The dictionary.
    /// - Returns: The reader.
    /// - Throws: `PipelineError.unreadableFile` when it cannot be opened.
    private static func open(_ url: URL) throws(PipelineError) -> DictionaryReader {
        do {
            return try DictionaryReader(url: url)
        } catch {
            throw .unreadableFile(file: url.path, reason: "\(error)")
        }
    }

    /// The next lines of a list that are gaps, enough for one chunk (P-GEN-2) if there are any
    /// more.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - candidates: Its lines not looked at yet.
    ///   - gaps: The filter.
    /// - Returns: The lines; none when the list has no more gaps.
    /// - Throws: `PipelineError` when the dictionary cannot be read.
    private static func nextLines(
        of list: GapList,
        from candidates: inout IndexingIterator<[GapLine]>,
        through gaps: inout GapFilter
    ) async throws(PipelineError) -> [GapLine] {
        var lines: [GapLine] = []
        while lines.count < PipelineConstants.chunkLines, let line = candidates.next() {
            if try await gaps.takes(line, list: list) {
                lines.append(line)
            }
        }
        return lines
    }

    /// Lists the chunks waiting, then writes new ones.
    ///
    /// - Parameter count: How many new chunks to write.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when an input is missing or unreadable or a file cannot be
    ///   written.
    internal func run(count: Int) async throws(PipelineError) -> [String] {
        let waiting = try waiting()
        var output = waiting.output
        var pendingNumbers = waiting.numbers
        guard count > 0 else {
            return output
        }
        let accepted = try AcceptedChunks.read(root: root)
        let dictionaryURL =
            dictionary ?? root.appendingPathComponent(PipelineConstants.dictionaryPath)
        let snapshot = try await DictionarySnapshot.read(
            url: dictionaryURL,
            answered: accepted.answeredKeys,
            exampleKeys: try GeneratorInstructions.read(root: root).exampleKeys
        )
        var gaps = GapFilter(
            snapshot: snapshot,
            dictionary: try Self.open(dictionaryURL),
            accepted: accepted,
            pending: waiting.lines
        )
        let headwordList = try headwords.map(HeadwordList.init(url:)) ?? .empty
        let lists = try ListSource(root: root, headwords: headwordList)
        let canaryNames = try worldCanaries()
        var written = 0
        for list in GapList.ordered where written < count {
            var candidates = try lists.lines(of: list, for: &gaps).makeIterator()
            while written < count {
                let lines = try await Self.nextLines(of: list, from: &candidates, through: &gaps)
                guard !lines.isEmpty else {
                    break
                }
                let number =
                    max(accepted.highestNumber(in: list), pendingNumbers[list] ?? 0) + 1
                pendingNumbers[list] = number
                let name = ChunkName(list: list, number: number)
                let pools = CanaryPools(
                    list: list,
                    lines: lines,
                    canaries: snapshot.canaries,
                    headwords: headwordList,
                    names: canaryNames
                )
                output.append(try write(name, lines: lines, pools: pools))
                written += 1
            }
        }
        if written < count {
            output += endLines
        }
        return output
    }

    /// The names that may be canaries of `world-names` (REQ-GEN-2, D-477).
    ///
    /// - Returns: Their search keys; none when there is no such file.
    /// - Throws: `PipelineError.unreadableFile` when the file is not UTF-8.
    private func worldCanaries() throws(PipelineError) -> Set<String> {
        let path = PipelineConstants.worldCanariesPath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path)
        else {
            return []
        }
        guard let text = String(data: data, encoding: .utf8) else {
            throw .unreadableFile(file: path, reason: "not UTF-8")
        }
        return Set(text.split(separator: "\n").map { SpellingKeys.searchKey(String($0)) })
    }

    /// Writes a new chunk: its lines with its canaries among them, and its canaries beside them
    /// (REQ-GEN-2, D-319).
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - lines: The lines of its list.
    ///   - pools: What its canaries are picked from.
    /// - Returns: The line to print.
    /// - Throws: `PipelineError.badChunk` when the pool cannot give P-GEN-3 canaries, or
    ///   `PipelineError.writeFailed`.
    private func write(_ name: ChunkName, lines: [GapLine], pools: CanaryPools)
        throws(PipelineError) -> String
    {
        let canaries = try Self.canaries(for: name, lines: lines, from: pools)
        let mixed = Self.placing(canaries.map(\.line), among: lines, name: name)
        try PendingChunk(name: name, root: root).write(lines: mixed, canaries: canaries)
        return "\(name): \(mixed.count) lines (\(lines.count) and \(canaries.count) canaries), "
            + "\(PipelineConstants.gapsFolder)/\(name).\(PipelineConstants.chunkLinesExtension)"
    }

    /// The chunks waiting: a line for each, their lines, and each list's highest number.
    ///
    /// - Returns: The lines to print, the lines waiting, and the numbers.
    /// - Throws: `PipelineError` when a waiting chunk cannot be read.
    private func waiting() throws(PipelineError) -> Waiting {
        var output: [String] = []
        var pendingLines: [GapLine] = []
        var pendingNumbers: [GapList: Int] = [:]
        for name in PendingChunk.names(root: root) {
            let chunk = PendingChunk(name: name, root: root)
            let lines = try chunk.lines()
            pendingLines += lines
            pendingNumbers[name.list] = max(pendingNumbers[name.list] ?? 0, name.number)
            let unanswered = try chunk.unanswered().count
            output.append(
                "\(name) waits: \(unanswered) of \(lines.count) lines unanswered, "
                    + "next part \(chunk.nextPartNumber)")
        }
        return Waiting(output: output, lines: pendingLines, numbers: pendingNumbers)
    }
}
