import Foundation
import PronounceKit

/// The importer of the override list, `data/overrides.jsonl`: its records as written (`05` §3).
///
/// Every line is hand-checked, so an invalid one fails the build instead of being logged
/// (REQ-IMP-2).
internal enum OverrideImporter {
    /// Reads the override list.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: Its records, in order.
    /// - Throws: `PipelineError.missingInput` when the file is missing or not UTF-8, and
    ///   `.invalidRecord` for an invalid line.
    internal static func records(root: URL) throws(PipelineError) -> [Record] {
        let path = PipelineConstants.overridesPath
        guard
            let data = FileManager.default.contents(atPath: root.appendingPathComponent(path).path),
            let text = String(data: data, encoding: .utf8)
        else {
            throw .missingInput(path)
        }
        return try RecordFileReader.records(from: text, file: path, isFromOverrideList: true)
    }
}
