import PronounceStore

/// Does the same work on many items, several at a time, and keeps their order.
internal enum ParallelWork {
    /// The results of some work on groups of items.
    ///
    /// - Parameters:
    ///   - items: The items.
    ///   - size: How many items one task takes.
    ///   - work: What to do with a task's items: a result for each, in their order.
    /// - Returns: The results, in the items' order.
    /// - Throws: `PipelineError`: the work's own, or `unreadableFile` for a dictionary that
    ///   cannot be read.
    internal static func map<Item: Sendable, Result: Sendable>(
        _ items: [Item],
        together size: Int,
        _ work: @escaping @Sendable (ArraySlice<Item>) async throws -> [Result]
    ) async throws(PipelineError) -> [Result] {
        let starts = Array(stride(from: 0, to: items.count, by: size))
        do {
            return try await withThrowingTaskGroup(of: (Int, [Result]).self) { group in
                for start in starts {
                    group.addTask {
                        (start, try await work(items[start..<min(start + size, items.count)]))
                    }
                }
                var parts: [Int: [Result]] = [:]
                for try await (start, results) in group {
                    parts[start] = results
                }
                return starts.flatMap { parts[$0] ?? [] }
            }
        } catch let error as PipelineError {
            throw error
        } catch {
            throw .unreadableFile(file: PipelineConstants.dictionaryPath, reason: "\(error)")
        }
    }
}
