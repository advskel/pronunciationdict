import Foundation

/// The name of a review chunk, `<list>-<number>`, as its files are named (REQ-REV-3).
internal struct ReviewChunkName: Sendable, Hashable, Comparable, CustomStringConvertible {
    /// What separates the list from the number.
    private static let separator: Character = "-"

    /// The list.
    internal let list: ReviewList

    /// The number, from 1.
    internal let number: Int

    /// The name as the files have it, such as `senses-3`.
    internal var description: String { "\(list.rawValue)\(Self.separator)\(number)" }

    /// Makes a name.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - number: The number.
    internal init(list: ReviewList, number: Int) {
        self.list = list
        self.number = number
    }

    /// Reads a name.
    ///
    /// - Parameter text: The text, such as `senses-3`; nil is given for any other.
    internal init?(_ text: String) {
        guard let cut = text.lastIndex(of: Self.separator),
            let parsedList = ReviewList(rawValue: String(text[..<cut])),
            let parsedNumber = Int(text[text.index(after: cut)...]), parsedNumber > 0,
            String(parsedNumber) == text[text.index(after: cut)...]
        else {
            return nil
        }
        self.init(list: parsedList, number: parsedNumber)
    }

    /// Orders names by list, then by number.
    ///
    /// - Parameters:
    ///   - lhs: One name.
    ///   - rhs: Another.
    /// - Returns: True when `lhs` comes first.
    internal static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.list != rhs.list ? lhs.list.rawValue < rhs.list.rawValue : lhs.number < rhs.number
    }

    /// The folder of waiting chunks.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The folder.
    internal static func waitingFolder(root: URL) -> URL {
        root.appendingPathComponent(PipelineConstants.reviewWorkFolder)
    }

    /// The names of every chunk waiting, in order.
    ///
    /// - Parameter root: The repository's folder.
    /// - Returns: The names.
    internal static func waiting(root: URL) -> [Self] {
        ChunkFiles.names(in: waitingFolder(root: root)).compactMap(Self.init).sorted()
    }

    /// The names of a list's accepted chunks, in order.
    ///
    /// - Parameters:
    ///   - list: The list.
    ///   - folder: The folder of accepted answers.
    /// - Returns: The names.
    internal static func accepted(_ list: ReviewList, in folder: URL) -> [Self] {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let suffix = "." + PipelineConstants.recordsExtension
        return files.filter { $0.hasSuffix(suffix) }
            .compactMap { Self(String($0.dropLast(suffix.count))) }
            .filter { $0.list == list }
            .sorted()
    }
}
