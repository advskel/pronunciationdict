import Foundation

/// Runs `review` (`05` §1, §4.2): writes chunks of what is left to ask of a list, with hidden
/// lines whose answer is certain, under `data/work/review/` (REQ-REV-2, REQ-REV-11).
internal struct ReviewRunner<Line: ReviewLine> {
    /// The repository's folder.
    internal let root: URL

    /// The list.
    internal let list: ReviewList

    /// How many lines a chunk asks, when not the list's own number (M31's pilot).
    internal var chunkLines: Int?

    /// Whether each line shows what we have, where the list can ask either way (REQ-REV-7).
    internal var showsOurs = false

    /// Lists the chunks waiting, then writes new ones.
    ///
    /// - Parameter count: How many new chunks to write.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when a build's file is missing, there are too few hidden lines,
    ///   or a file cannot be written.
    internal func run(count: Int) throws(PipelineError) -> [String] {
        var output: [String] = []
        var taken: Set<Line> = []
        for name in ReviewChunkName.waiting(root: root) where name.list == list {
            let chunk = ReviewChunk<Line>(name: name, root: root)
            taken.formUnion(try chunk.lines().filter { !$0.isHidden }.map { $0.showing(true) })
            output.append(
                "\(name) waits: \(try chunk.unanswered().count) lines unanswered, next part "
                    + "\(chunk.files.nextPartNumber)")
        }
        guard count > 0 else {
            return output
        }
        var left = try questions().filter { !taken.contains($0.showing(true)) }[...]
        let controls: [Line] =
            list.hiddenLines == 0
            ? []
            : try CategoryLines.read(
                root.appendingPathComponent(list.controlsPath), path: list.controlsPath)
        var number = lastNumber()
        for _ in 0..<count where !left.isEmpty {
            number += 1
            let name = ReviewChunkName(list: list, number: number)
            let asked = left.prefix(chunkLines ?? list.chunkLines)
            left = left.dropFirst(asked.count)
            let hidden = try hidden(for: name, besides: Set(asked.map(\.subject)), from: controls)
            var order = ChunkSeed(text: name.description)
            let lines = (asked + hidden).shuffled(using: &order).map { $0.showing(showsOurs) }
            try ReviewChunk<Line>(name: name, root: root).write(lines)
            output.append(
                "\(name): \(lines.count) lines (\(asked.count) and \(hidden.count) hidden)")
        }
        if left.isEmpty {
            output.append("Nothing more is left to ask (REQ-REV-1).")
        }
        return output
    }

    /// What the last build left to ask, in the order it is asked, without the lines that a chunk
    /// accepted since then covers (REQ-REV-5).
    ///
    /// - Returns: The lines.
    /// - Throws: `PipelineError` when the file is missing or unreadable.
    private func questions() throws(PipelineError) -> [Line] {
        let written: [Line] = try CategoryLines.read(
            root.appendingPathComponent(list.questionsPath), path: list.questionsPath)
        let answered = try list.answeredFingerprints(
            in: root.appendingPathComponent(PipelineConstants.reviewFolder))
        let lines = written.filter { !answered.contains($0.fingerprint) }
        guard list.isShuffled else {
            return lines
        }
        var seed = ChunkSeed(text: PipelineConstants.reviewFolder)
        return lines.shuffled(using: &seed)
    }

    /// The highest number of the list's accepted and waiting chunks.
    ///
    /// - Returns: The number; 0 for none.
    private func lastNumber() -> Int {
        let folder = root.appendingPathComponent(PipelineConstants.reviewFolder)
        let waiting = ReviewChunkName.waiting(root: root).filter { $0.list == list }
        return (ReviewChunkName.accepted(list, in: folder) + waiting).map(\.number).max() ?? 0
    }

    /// Picks a chunk's hidden lines by its seed, as many of each group as go evenly (P-REV-3,
    /// P-REV-10).
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - asked: What the chunk asks about, which is not hidden in it too.
    ///   - controls: The lines whose answer is certain.
    /// - Returns: The list's number of lines.
    /// - Throws: `PipelineError.badChunk` when there are too few.
    private func hidden(
        for name: ReviewChunkName, besides asked: Set<String>, from controls: [Line]
    ) throws(PipelineError) -> [Line] {
        guard list.hiddenLines > 0 else {
            return []
        }
        var seed = ChunkSeed(text: "\(name) hidden")
        let pool = controls.filter { !asked.contains($0.subject) }.shuffled(using: &seed)
        let groups = Dictionary(grouping: pool, by: \.hiddenGroup).sorted { $0.key < $1.key }
        var picked: [Line] = []
        for (place, group) in groups.enumerated() {
            // The first groups take what does not go evenly.
            let share = (list.hiddenLines + groups.count - 1 - place) / groups.count
            picked += group.value.prefix(share)
        }
        guard picked.count == list.hiddenLines else {
            throw .badChunk(
                "Only \(picked.count) lines whose answer is certain can be hidden in \(name), "
                    + "fewer than the \(list.hiddenLines) it needs (REQ-REV-2, REQ-REV-11).")
        }
        return picked
    }
}
