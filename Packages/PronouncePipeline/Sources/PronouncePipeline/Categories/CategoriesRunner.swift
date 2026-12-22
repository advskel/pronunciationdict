import Foundation

/// Runs `categories` (`05` §1, §4.1): writes chunks of what the last build left to ask, with
/// hidden lines of known kind, under `data/work/categories/` (REQ-CAT-6).
internal struct CategoriesRunner {
    /// The repository's folder.
    internal let root: URL

    /// The questions in the order their chunks take them: the popular spellings, the other
    /// spellings, and the topics, each shuffled by a fixed seed, so that the first chunks are a
    /// fair sample of each.
    ///
    /// - Parameter questions: The questions of the last build.
    /// - Returns: Each group's questions.
    private static func groups(_ questions: [CategoryQuestion]) -> [[CategoryQuestion]] {
        let spellings = questions.filter { $0.list == .spellings }
        let popular = spellings.prefix(PipelineConstants.popularSpellingsAsked)
        let groups = [
            Array(popular), Array(spellings.dropFirst(popular.count)),
            questions.filter { $0.list == .topicEntries },
        ]
        return groups.map { group in
            var seed = ChunkSeed(text: PipelineConstants.categoriesFolder)
            return group.shuffled(using: &seed)
        }
    }

    /// Lists the chunks waiting, then writes new ones.
    ///
    /// - Parameter count: How many new chunks to write.
    /// - Returns: The lines to print.
    /// - Throws: `PipelineError` when a build's file is missing, there are too few hidden lines,
    ///   or a file cannot be written.
    internal func run(count: Int) throws(PipelineError) -> [String] {
        var output: [String] = []
        var taken: Set<CategoryQuestion> = []
        for name in CategoryChunk.names(root: root) {
            let chunk = CategoryChunk(name: name, root: root)
            taken.formUnion(try chunk.lines().map(\.question))
            output.append(
                "\(name) waits: \(try chunk.unanswered().count) lines unanswered, next part "
                    + "\(chunk.nextPartNumber)")
        }
        guard count > 0 else {
            return output
        }
        let questions: [CategoryQuestion] = try CategoryLines.read(
            root.appendingPathComponent(PipelineConstants.uncategorizedPath),
            path: PipelineConstants.uncategorizedPath)
        let controls: [CategoryControl] = try CategoryLines.read(
            root.appendingPathComponent(PipelineConstants.categoryControlsPath),
            path: PipelineConstants.categoryControlsPath)
        var groups = Self.groups(questions.filter { !taken.contains($0) })
        var written = 0
        while written < count, groups.contains(where: { !$0.isEmpty }) {
            for index in groups.indices where written < count && !groups[index].isEmpty {
                let asked = Array(groups[index].prefix(PipelineConstants.categoryChunkLines))
                groups[index].removeFirst(asked.count)
                let name = nextName(asked[0].list)
                let hidden = try hidden(for: name, from: controls)
                var seed = ChunkSeed(text: name.description)
                let lines = (asked.map(CategoryControl.init(asking:)) + hidden)
                    .shuffled(using: &seed)
                try CategoryChunk(name: name, root: root).write(lines)
                output.append(
                    "\(name): \(lines.count) lines (\(asked.count) and \(hidden.count) hidden)")
                written += 1
            }
        }
        if written < count {
            output.append("Nothing is left to ask (REQ-CAT-3).")
        }
        return output
    }

    /// The name of a list's next chunk, after every accepted and waiting one.
    ///
    /// - Parameter list: The list.
    /// - Returns: The name.
    private func nextName(_ list: CategoryQuestion.List) -> CategoryChunkName {
        let folder = root.appendingPathComponent(PipelineConstants.categoriesFolder)
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let accepted = files.compactMap { file in
            CategoryChunkName(String(file.prefix { $0 != "." }))
        }
        let numbers = (accepted + CategoryChunk.names(root: root)).filter { $0.list == list }
            .map(\.number)
        return CategoryChunkName(list: list, number: (numbers.max() ?? 0) + 1)
    }

    /// Picks a chunk's hidden lines by its seed: for spellings, ordinary words and names of
    /// known kind by halves; for topics, articles whose infobox decides (P-CAT-3).
    ///
    /// - Parameters:
    ///   - name: The chunk's name.
    ///   - controls: The lines of known kind.
    /// - Returns: P-CAT-3 lines.
    /// - Throws: `PipelineError.badChunk` when there are too few.
    private func hidden(for name: CategoryChunkName, from controls: [CategoryControl])
        throws(PipelineError) -> [CategoryControl]
    {
        var seed = ChunkSeed(text: "\(name) hidden")
        let pool = controls.filter { $0.question.list == name.list }.shuffled(using: &seed)
        let words = pool.filter(\.isWord).prefix(PipelineConstants.categoryHiddenWords)
        let names = pool.filter { !$0.isWord }
            .prefix(PipelineConstants.categoryHiddenLines - words.count)
        let picked = Array(words) + Array(names)
        guard picked.count == PipelineConstants.categoryHiddenLines else {
            throw .badChunk(
                "Only \(picked.count) lines of known kind can be hidden in \(name), fewer than "
                    + "P-CAT-3's \(PipelineConstants.categoryHiddenLines) (REQ-CAT-6).")
        }
        return picked
    }
}
