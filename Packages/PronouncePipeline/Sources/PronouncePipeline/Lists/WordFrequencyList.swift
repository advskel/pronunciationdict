import Foundation
import PronounceKit

/// The word frequency list, wordfreq's English list, in its own order, most frequent first
/// (D-115): it gives words their popularity (REQ-IDX-2) and the report its two word lists
/// (D-116).
internal struct WordFrequencyList: Equatable {
    /// The format the file's header names: frequencies in centibels.
    private static let format = "cB"

    /// The header's key for the format.
    private static let formatKey = "format"

    /// The words, most frequent first; words of one frequency in the file's order.
    internal let words: [String]

    /// How rare each word is, in the file's centibels, hundredths of a factor of ten below every
    /// word of a text (D-508); none for a list made without the file.
    internal var rarities: [Int] = []

    /// Each word with its rank, its place in the list, 1 the most frequent (D-115).
    internal var ranked: [NameListEntry] {
        words.enumerated().map { index, word in
            NameListEntry(name: word, rank: index + 1)
        }
    }

    /// The best rank of each search key (D-115).
    internal var ranks: [String: Int] {
        Self.ranks(of: ranked)
    }

    /// Reads wordfreq's file: gzip, holding a MessagePack list of a header and then the words
    /// of each frequency, most frequent first.
    ///
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - file: The file's path, for errors.
    /// - Returns: The list.
    /// - Throws: `PipelineError.unreadableFile` when the file is not of that shape.
    internal static func read(_ data: Data, file: String) throws(PipelineError) -> Self {
        guard let packed = GzipFile.inflate(data) else {
            throw .unreadableFile(file: file, reason: "not a gzip file, or a damaged one")
        }
        let document: MessagePackValue
        do {
            document = try MessagePackReader.read([UInt8](packed))
        } catch {
            throw .unreadableFile(file: file, reason: error.description)
        }
        guard case .array(let items) = document, case .map(let header) = items.first,
            header[formatKey] == .string(format)
        else {
            throw .unreadableFile(file: file, reason: "no header naming the format cB")
        }
        var collected: [String] = []
        var levels: [Int] = []
        for (rarity, bucket) in items.dropFirst().enumerated() {
            guard case .array(let values) = bucket else {
                throw .unreadableFile(file: file, reason: "a frequency that is not a list")
            }
            for value in values {
                guard case .string(let word) = value else {
                    throw .unreadableFile(file: file, reason: "a word that is not a text")
                }
                collected.append(word)
                levels.append(rarity)
            }
        }
        return Self(words: collected, rarities: levels)
    }

    /// Indexes ranks by search key: a key takes the best rank of the words that fold to it, as
    /// the name lists do (D-108, D-115).
    ///
    /// - Parameter ranked: Words with their ranks.
    /// - Returns: The best rank of each search key; a word that folds to nothing is left out.
    internal static func ranks(of ranked: [NameListEntry]) -> [String: Int] {
        var index: [String: Int] = [:]
        for entry in ranked {
            let key = SpellingKeys.searchKey(entry.name)
            guard !key.isEmpty else {
                continue
            }
            index[key] = min(index[key] ?? entry.rank, entry.rank)
        }
        return index
    }

    /// Whether a word is made only of the letters a to z, with any apostrophe inside (D-116).
    ///
    /// - Parameter word: The word.
    /// - Returns: True for such a word.
    private static func isPlainWord(_ word: String) -> Bool {
        word.split(separator: "'", omittingEmptySubsequences: false).allSatisfy { part in
            !part.isEmpty && part.unicodeScalars.allSatisfy { ("a"..."z").contains($0) }
        }
    }

    /// The first words made only of the letters a to z, with any apostrophe inside: the report's
    /// word lists (D-116).
    ///
    /// - Parameter count: How many.
    /// - Returns: The words, most frequent first.
    internal func testWords(_ count: Int) -> [String] {
        Array(words.lazy.filter(Self.isPlainWord).prefix(count))
    }
}
