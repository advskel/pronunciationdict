import Foundation
import PronounceKit
import PronounceStore
import Synchronization

/// Merges the lone names of the direct calls in batches, on every core, and puts them into a file
/// of rare names as it goes, since all of them together need far more memory than the Mac has
/// (D-494, REQ-DB-11).
///
/// Each batch goes through the same merge as every other name, with the native forms of its search
/// keys and without what could not touch it. A name that no row of `rare_name` holds goes back to
/// be merged with the rest.
internal struct RareNameBuild: Sendable {
    /// What the batches made.
    internal struct Outcome: Sendable {
        /// What is in the file.
        internal var totals = RareTotals()

        /// The records of the names that are to be merged with the rest.
        internal var others: [Record] = []

        /// The search keys that were lone but that no row holds.
        internal var givenBack: Set<String> = []

        /// How many answers were read.
        internal var rowsRead = 0

        /// The answers that are no name (D-521).
        internal var rejects: [RejectedRow] = []

        /// Adds another batch's.
        ///
        /// - Parameter other: The other's.
        internal mutating func add(_ other: Self) {
            totals.add(other.totals)
            others += other.others
            givenBack.formUnion(other.givenBack)
            rowsRead += other.rowsRead
            rejects += other.rejects
        }
    }

    /// How many files of answers go into a batch, 500 names each.
    internal static let filesPerBatch = 10

    /// The answers.
    internal let names: DirectNames

    /// Which of them are lone.
    internal let lone: LoneNames

    /// The merge of the whole dictionary.
    internal let merger: Merger

    /// The records of native forms, by their search key.
    internal let natives: [String: [SourcedRecord]]

    /// The spellings that the test lists ask about, in small letters (REQ-OUT-3).
    internal let asked: Set<String>

    /// The files of a batch.
    internal let filesPerBatch: Int

    /// Merges every batch.
    ///
    /// - Parameter file: Where the rows go.
    /// - Returns: What became of the names.
    /// - Throws: `PipelineError` for a file that cannot be read or written, or as the merge does.
    internal func run(into file: RareNameFile) throws(PipelineError) -> Outcome {
        let starts = Array(stride(from: 0, to: names.files.count, by: filesPerBatch))
        let results = Mutex<[Result<Outcome, PipelineError>]>(
            Array(repeating: .success(Outcome()), count: starts.count))
        DispatchQueue.concurrentPerform(iterations: starts.count) { index in
            let files = names.files[starts[index]...].prefix(filesPerBatch)
            let result = autoreleasepool {
                Result { () throws(PipelineError) in try batch(files, into: file) }
            }
            results.withLock { $0[index] = result }
        }
        var outcome = Outcome()
        for result in results.withLock(\.self) {
            outcome.add(try result.get())
        }
        return outcome
    }

    /// Reads and merges one batch.
    ///
    /// - Parameters:
    ///   - files: Its files.
    ///   - file: Where the rows go.
    /// - Returns: What became of its names.
    /// - Throws: `PipelineError`, as `run(into:)` does.
    private func batch(_ files: ArraySlice<URL>, into file: RareNameFile) throws(PipelineError)
        -> Outcome
    {
        var outcome = Outcome()
        var records: [Record] = []
        for part in files {
            let read = try names.records(of: part)
            outcome.rowsRead += read.records.count + read.rejects.count
            outcome.rejects += read.rejects
            records += read.records.filter { lone.contains($0.spelling) }
            outcome.others += read.records.filter { !lone.contains($0.spelling) }
        }
        while !records.isEmpty {
            let merged = try merge(records)
            let misfits: [IndexedEntry]
            do {
                misfits = try file.add(merged.entries, searchKeys: merged.searchKeys)
            } catch {
                throw .writeFailed(path: file.url.path, reason: "\(error)")
            }
            guard !misfits.isEmpty else {
                outcome.totals = RareTotals(of: merged, asked: asked)
                return outcome
            }
            // Without them the others are merged once more, so that no figure counts them.
            let keys = Set(misfits.flatMap(\.keys))
            let back = records.filter { keys.contains(SpellingKeys.searchKey($0.spelling)) }
            guard !back.isEmpty else {
                throw .mergeFailed(
                    spelling: misfits[0].entry.spelling, reason: "no answer has its search key")
            }
            outcome.others += back
            outcome.givenBack.formUnion(back.map { SpellingKeys.searchKey($0.spelling) })
            records.removeAll { keys.contains(SpellingKeys.searchKey($0.spelling)) }
        }
        return outcome
    }

    /// Merges some names with the native forms of their search keys.
    ///
    /// - Parameter records: The names.
    /// - Returns: The merge's result.
    /// - Throws: `PipelineError`, as the merge does.
    private func merge(_ records: [Record]) throws(PipelineError) -> MergeResult {
        let forms = records.flatMap { natives[SpellingKeys.searchKey($0.spelling)] ?? [] }
        return try merger.forNames(records.map(\.spelling))
            .merge(
                records.map { SourcedRecord(source: PipelineConstants.generated, record: $0) }
                    + forms)
    }
}
