import Foundation

/// Runs `review` (`05` §1, §4.2): writes chunks of what the last build left to ask, with hidden
/// lines whose answer is certain, under `data/work/review/` (REQ-REV-2).
internal struct ReviewRunner {
    /// The repository's folder.
    internal let root: URL

    /// The list.
    internal let list: ReviewList

    /// Lists the chunks waiting, then writes new ones.
    ///
    /// - Parameter count: How many new chunks to write.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when a build's file is missing, there are too few hidden lines,
    ///   or a file cannot be written.
    internal func run(count: Int) throws(PipelineError) -> [String] {
        var output: [String] = []
        var taken: Set<SenseQuestion> = []
        for name in ReviewChunk.names(root: root) where name.list == list {
            let chunk = ReviewChunk(name: name, root: root)
            taken.formUnion(try chunk.lines().filter { !$0.isHidden }.map(\.question))
            output.append(
                "\(name) waits: \(try chunk.unanswered().count) lines unanswered, next part "
                    + "\(chunk.files.nextPartNumber)")
        }
        guard count > 0 else {
            return output
        }
        let questions: [SenseQuestion] = try CategoryLines.read(
            root.appendingPathComponent(PipelineConstants.sensesPath),
            path: PipelineConstants.sensesPath)
        let controls: [SenseControl] = try CategoryLines.read(
            root.appendingPathComponent(PipelineConstants.senseControlsPath),
            path: PipelineConstants.senseControlsPath)
        var seed = ChunkSeed(text: PipelineConstants.reviewFolder)
        var left = questions.filter { !taken.contains($0) }.shuffled(using: &seed)[...]
        var number = lastNumber()
        for _ in 0..<count where !left.isEmpty {
            number += 1
            let name = ReviewChunkName(list: list, number: number)
            let asked = left.prefix(PipelineConstants.reviewChunkLines)
            left = left.dropFirst(asked.count)
            let hidden = try hidden(
                for: name, besides: Set(asked.map(\.spelling)), from: controls)
            var order = ChunkSeed(text: name.description)
            let lines =
                (asked.map { SenseControl(question: $0, isHidden: false, expected: []) } + hidden)
                .shuffled(using: &order)
            try ReviewChunk(name: name, root: root).write(lines)
            output.append(
                "\(name): \(lines.count) lines (\(asked.count) and \(hidden.count) hidden)")
        }
        if left.isEmpty {
            output.append("Nothing more is left to ask (REQ-REV-1).")
        }
        return output
    }

    /// The highest number of the list's accepted and waiting chunks.
    ///
    /// - Returns: The number; 0 for none.
    private func lastNumber() -> Int {
        let folder = root.appendingPathComponent(PipelineConstants.reviewFolder)
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let accepted = files.compactMap { ReviewChunkName(String($0.prefix { $0 != "." })) }
        return (accepted + ReviewChunk.names(root: root)).filter { $0.list == list }
            .map(\.number).max() ?? 0
    }

    /// Picks a chunk's hidden lines by its seed: half split words, half whole ones (P-REV-3).
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - asked: The words the chunk asks about, which are not hidden in it too.
    ///   - controls: The lines whose answer is certain.
    /// - Returns: P-REV-3 lines.
    /// - Throws: `PipelineError.badChunk` when there are too few.
    private func hidden(
        for name: ReviewChunkName, besides asked: Set<String>, from controls: [SenseControl]
    ) throws(PipelineError) -> [SenseControl] {
        var seed = ChunkSeed(text: "\(name) hidden")
        let pool = controls.filter { !asked.contains($0.question.spelling) }.shuffled(using: &seed)
        let half = PipelineConstants.reviewHiddenOfEach
        let split = pool.filter { !$0.expected.isEmpty }.prefix(half)
        let whole = pool.filter(\.expected.isEmpty).prefix(half)
        guard split.count == half, whole.count == half else {
            throw .badChunk(
                "Only \(split.count) split words and \(whole.count) whole ones can be hidden in "
                    + "\(name), fewer than the \(half) of each that P-REV-3 wants (REQ-REV-2).")
        }
        return Array(split) + Array(whole)
    }
}
