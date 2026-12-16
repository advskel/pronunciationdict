import Foundation
import PronounceKit

/// The importer of Moby Pronunciator II's `mpron.txt` (`05` §3).
///
/// The file is in Mac Roman (D-178), one headword and its pronunciation a line, read with Moby's
/// key (`03` §3.5, D-179). `_` in a headword is a space, and a part-of-speech mark after a slash
/// gives a tag. Moby is case-aware: a headword with a capital and a small letter is written as a
/// `name`, which the merge keeps only when a Census list confirms it (D-180).
internal struct MobyImporter: SourceImporter {
    /// The tags of the marks after a headword's slash (`05` §3, D-179).
    private static let marks: [String: PronunciationTag] = [
        "n": .noun, "v": .verb, "aj": .adjective, "av": .adverb, "inj": .interjection,
        "prp": .preposition,
    ]

    /// The letters that start a contraction: a capital, an apostrophe, and a small letter.
    private static let contractionLength = 3

    /// The character before a part-of-speech mark.
    private static let tagSeparator: Character = "/"

    /// The character Moby writes for a space in a headword.
    private static let wordSeparator: Character = "_"

    /// Reads one line.
    ///
    /// - Parameter line: The line, such as `abuse/n /@/'b/j//u/s`.
    /// - Returns: Its pronunciation, spelling, kind, and tags.
    /// - Throws: `RejectReason` for a line of the wrong shape, an unknown mark, or a
    ///   pronunciation the reader refuses.
    private static func read(_ line: String) throws(RejectReason) -> MobyLine {
        guard let space = line.firstIndex(of: " ") else {
            throw .malformedRow
        }
        var headword = String(line[..<space])
        let pronunciation = String(line[line.index(after: space)...])
        var tags: [PronunciationTag] = []
        if let slash = headword.lastIndex(of: tagSeparator) {
            let mark = String(headword[headword.index(after: slash)...])
            guard let tag = Self.marks[mark] else {
                throw .unknownTag(mark)
            }
            tags = [tag]
            headword = String(headword[..<slash])
        }
        let spelling = headword.replacing(String(wordSeparator), with: " ")
        let ipa: AmericanIPA
        do throws(NotationError) {
            // D-190: the headword tells whether t/S/ is tʃ or t then ʃ.
            ipa = try MobyReader.read(pronunciation, headword: spelling)
        } catch {
            throw .notation(error)
        }
        return MobyLine(ipa: ipa, spelling: spelling, kind: kind(of: spelling), tags: tags)
    }

    /// A headword's kind (D-180): a `name` when it starts with a capital and has a small letter,
    /// unless a capital, an apostrophe, and a small letter start it (*I'd*); a `word` otherwise.
    ///
    /// - Parameter spelling: The headword.
    /// - Returns: The kind.
    internal static func kind(of spelling: String) -> EntryKind {
        let characters = Array(spelling)
        guard let first = characters.first, first.isUppercase,
            characters.contains(where: \.isLowercase)
        else {
            return .word
        }
        // A capital, an apostrophe, and a small letter, as in *I'd*.
        let contraction = characters.prefix(Self.contractionLength)
        let contracted =
            contraction.count == Self.contractionLength
            && SpellingKeys.isApostrophe(contraction[1])
            && contraction[contraction.count - 1].isLowercase
        return contracted ? .word : .name
    }

    /// Reads the file.
    ///
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - file: The file's name, for errors.
    /// - Returns: One record for each spelling and kind, the rejected lines, and the count.
    /// - Throws: `PipelineError.unreadableFile` when the bytes are not Mac Roman text.
    internal func importRows(from data: Data, file: String) throws(PipelineError) -> ImportResult {
        guard let text = String(data: data, encoding: .macOSRoman) else {
            throw .unreadableFile(file: file, reason: "not Mac Roman")
        }
        var collector = RecordCollector()
        var rejects: [RejectedRow] = []
        var rowsRead = 0
        for (index, line) in text.fileLines.enumerated() where !line.trimmingSpaces.isEmpty {
            rowsRead += 1
            // The file's last line ends with a CR and no LF.
            let row = String(line).trimmingCharacters(in: .newlines)
            do throws(RejectReason) {
                let read = try Self.read(row)
                collector.add(
                    read.ipa, spelling: read.spelling, kind: read.kind, tags: read.tags)
            } catch {
                rejects.append(
                    RejectedRow(location: "line \(index + 1)", reason: error, text: row))
            }
        }
        let made = collector.records()
        return ImportResult(
            rowsRead: rowsRead,
            records: made.records,
            rejects: rejects + made.rejects,
            nullsSkipped: 0,
            flapsWithoutT: []
        )
    }
}
