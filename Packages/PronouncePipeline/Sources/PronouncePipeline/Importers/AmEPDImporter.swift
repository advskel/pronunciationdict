import Foundation
import PronounceKit

/// The importer of AmEPD's file `cmudict` (`05` §3).
///
/// Each line is a headword and its ARPAbet with AX and AXR (`03` §3.3). A suffix in parentheses
/// numbers a variant or gives a part of speech (D-98). The comment's metadata gives usage tags,
/// marks a person's name or a place or company (D-99), and marks varieties of English (D-100).
/// AmEPD is not case-aware, so its capitals are lowered (D-101).
internal struct AmEPDImporter: SourceImporter {
    /// The start of the file's header lines, which are not entries.
    private static let headerPrefix = ";;;"

    /// D-98: AmEPD's part-of-speech tags as P-ENT-3's.
    private static let tagCodes: [String: PronunciationTag] = [
        "noun": .noun, "verb": .verb, "adj": .adjective, "adj@attr": .adjective,
        "adj@pred": .adjective, "adv": .adverb, "det": .determiner, "verb@past": .past,
        "pron": .pronoun, "prep": .preposition, "intj": .interjection, "conj": .conjunction,
        "num": .numeral,
    ]

    /// D-99: the name marks that make a row a person's name, by the part before any `/`.
    private static let personMarks: Set<String> = [
        "family", "male", "female", "patronym", "nickname",
    ]

    /// D-99: the name marks that reject a row, by the part before any `/`.
    private static let thingMarks: Set<String> = ["place", "company"]

    /// D-100: the start of a language mark for a variety of English.
    private static let englishVarietyPrefix = "en-"

    /// D-100: the mark for American English, which keeps a row.
    private static let americanEnglish = "en-US"

    /// Reads one entry.
    ///
    /// - Parameter row: The line.
    /// - Returns: The pronunciation, with the spelling in small letters, the kind, and the tags.
    /// - Throws: `RejectReason` for a line that is rejected or skipped.
    private static func read(_ row: String) throws(RejectReason) -> ImportedPronunciation {
        guard let line = ARPAbetLine(row), let comment = AmEPDComment(line.comment) else {
            throw .malformedRow
        }
        var found: [PronunciationTag] = []
        if let suffix = line.suffix, !line.isVariantNumber {
            guard let tag = tagCodes[suffix] else {
                throw .unknownTag(suffix)
            }
            found.append(tag)
        }
        // D-100: skip a row marked only for varieties of English other than American.
        let languages = comment.languages
        if !languages.isEmpty, !languages.contains(americanEnglish),
            languages.allSatisfy({ $0.hasPrefix(englishVarietyPrefix) })
        {
            throw .otherVarietyOfEnglish
        }
        let entryKind = try kind(forNames: comment.names)
        found += comment.usages.map(PronunciationTag.usage)
        let ipa: AmericanIPA
        do {
            ipa = try ARPAbetReader.read(line.phonemes)
        } catch {
            throw .notation(error)
        }
        // Not case-aware: the spelling in small letters (D-101).
        return ImportedPronunciation(
            ipa: ipa, spelling: line.headword.lowercased(), kind: entryKind, tags: found)
    }

    /// Decides the kind from the name marks (D-99, D-101).
    ///
    /// - Parameter names: The row's name marks.
    /// - Returns: `name` for a person's name, `word` for a row without a mark.
    /// - Throws: `RejectReason.namesPlaceOrCompany` for a place or a company, and
    ///   `.unknownTag` for a mark the rules do not know.
    private static func kind(forNames names: [String]) throws(RejectReason) -> EntryKind {
        var result = EntryKind.word
        for mark in names {
            let base = String(mark.split(separator: "/", maxSplits: 1).first ?? "")
            if thingMarks.contains(base) {
                throw .namesPlaceOrCompany
            }
            guard personMarks.contains(base) else {
                throw .unknownTag("name: \(mark)")
            }
            result = .name
        }
        return result
    }

    /// Reads the file.
    ///
    /// - Parameters:
    ///   - data: The file's bytes.
    ///   - file: The file's name, for errors.
    /// - Returns: One record for each spelling and kind, the rejected or skipped entries, and the
    ///   count of entries, header lines left out.
    /// - Throws: `PipelineError.unreadableFile` when the file is not UTF-8.
    internal func importRows(from data: Data, file: String) throws(PipelineError) -> ImportResult {
        guard let text = String(data: data, encoding: .utf8) else {
            throw .unreadableFile(file: file, reason: "not UTF-8")
        }
        var collector = RecordCollector()
        var rejects: [RejectedRow] = []
        var rowsRead = 0
        for (index, line) in text.fileLines
            .enumerated()
        where !line.trimmingSpaces.isEmpty && !line.hasPrefix(Self.headerPrefix) {
            rowsRead += 1
            let row = String(line)
            do throws(RejectReason) {
                let read = try Self.read(row)
                collector.add(read.ipa, spelling: read.spelling, kind: read.kind, tags: read.tags)
            } catch {
                let location = "line \(index + 1)"
                rejects.append(RejectedRow(location: location, reason: error, text: row))
            }
        }
        let made = collector.records()
        let all = rejects + made.rejects
        return ImportResult(
            rowsRead: rowsRead,
            records: made.records,
            rejects: all,
            nullsSkipped: 0,
            flapsWithoutT: []
        )
    }
}
