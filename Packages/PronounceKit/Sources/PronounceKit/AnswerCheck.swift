import Foundation

/// The checks of a valid answer from a model (`08` §1), shared by the app's engines and the
/// pipeline's bulk answers and evaluation, so that what is measured is what ships (REQ-FB-10,
/// D-84).
public enum AnswerCheck {
    /// The field of a respelling, which an answer may carry but is never read (REQ-ANS-5).
    private static let respellingField = "respelling"

    /// The field of a record's pronunciations.
    private static let pronunciationsField = "prons"

    /// The field of a pronunciation's IPA.
    private static let ipaField = "ipa"

    /// The field of a pronunciation's language.
    private static let languageField = "lang"

    /// Checks an answer an engine gave as records (REQ-ANS-1, REQ-ANS-2).
    ///
    /// The record format's own rules, an original's checks (REQ-ANS-3), and the labels a record
    /// may carry (REQ-ANS-4) hold already, since every `Record` is checked when it is made.
    ///
    /// - Parameters:
    ///   - records: The answer.
    ///   - query: The query that was asked.
    /// - Returns: The records kept: those spelled with the query's search key.
    /// - Throws: `AnswerError` when the answer has the wrong number of records or none is kept.
    public static func check(_ records: [Record], query: String) throws(AnswerError) -> [Record] {
        try checkCount(records.count)
        return try matching(records, query: query)
    }

    /// Checks an answer given as lines of the record format (REQ-ANS-1 to REQ-ANS-5).
    ///
    /// A `respelling` field is removed first (REQ-ANS-5), and each `en-US` IPA is read under
    /// `03` §3.1 and normalized in General American form, whatever its label, `local` and
    /// `self` included (REQ-ANS-4, D-366), each reading of an optional part becoming a
    /// pronunciation (REQ-ANS-2). Readings that coincide, such as `/kæt/` and `kæt`, are kept
    /// once. A line that cannot then be read as a record is discarded.
    ///
    /// - Parameters:
    ///   - lines: The answer, one record to a line.
    ///   - query: The query that was asked.
    /// - Returns: The records kept.
    /// - Throws: `AnswerError` when the answer has the wrong number of lines or none is kept.
    public static func check(lines: [String], query: String) throws(AnswerError) -> [Record] {
        try checkCount(lines.count)
        let records = lines.compactMap { line in
            cleaned(line).flatMap { try? RecordReader.read($0) }
        }
        return try matching(records, query: query)
    }

    /// Checks the number of records (REQ-ANS-1).
    ///
    /// - Parameter count: The number.
    /// - Throws: `AnswerError.recordCount` when it is outside REQ-ANS-1's range.
    private static func checkCount(_ count: Int) throws(AnswerError) {
        guard (1...KitConstants.mostAnswerRecords).contains(count) else {
            throw .recordCount(count)
        }
    }

    /// The records spelled with the query's search key (REQ-ANS-2).
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - query: The query.
    /// - Returns: The records kept.
    /// - Throws: `AnswerError.noValidRecord` when none is kept.
    private static func matching(_ records: [Record], query: String) throws(AnswerError)
        -> [Record]
    {
        let key = SpellingKeys.searchKey(query)
        let kept = records.filter { !key.isEmpty && SpellingKeys.searchKey($0.spelling) == key }
        guard !kept.isEmpty else {
            throw .noValidRecord
        }
        return kept
    }

    /// A line with its respellings removed and its `en-US` IPA read under `03` §3.1.
    ///
    /// - Parameter line: The line.
    /// - Returns: The line to read, or nil when it is not a JSON object or an `en-US` IPA
    ///   cannot be read.
    private static func cleaned(_ line: String) -> String? {
        guard RecordSyntax.isOneObject(line),
            var object = try? JSONSerialization.jsonObject(with: Data(line.utf8))
                as? [String: Any]
        else {
            return nil
        }
        object[respellingField] = nil
        if let pronunciations = object[pronunciationsField] as? [Any] {
            var read: [Any] = []
            // REQ-ANS-2: a reading that another already gave is kept once, so the record is
            // not refused for the same pronunciation twice (REQ-REC-3, R4-12).
            var readTexts: Set<String> = []
            for item in pronunciations {
                guard var pronunciation = item as? [String: Any] else {
                    read.append(item)
                    continue
                }
                pronunciation[respellingField] = nil
                let language = pronunciation[languageField] as? String
                guard language == nil || language == KitConstants.americanEnglish,
                    let ipa = pronunciation[ipaField] as? String
                else {
                    read.append(pronunciation)
                    continue
                }
                guard let readings = try? GeneralIPAReader.readings(of: ipa) else {
                    return nil
                }
                for reading in readings where readTexts.insert(reading.text).inserted {
                    var copy = pronunciation
                    copy[ipaField] = reading.text
                    read.append(copy)
                }
            }
            object[pronunciationsField] = read
        }
        guard let data = try? JSONSerialization.data(withJSONObject: object) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }
}
