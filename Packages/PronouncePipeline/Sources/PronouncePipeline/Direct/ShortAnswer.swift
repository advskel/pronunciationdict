import Foundation
import PronounceKit

/// One answer in the short form `name|American|language|written|own` (REQ-GEN-12, D-502).
internal enum ShortAnswer: Equatable, Sendable {
    /// The model says that the line is no name in any language.
    case noName

    /// The name's sound, with its native form where that is known.
    case record(Record)

    /// The line breaks a rule, so the name is asked again.
    case refused

    /// What parts the fields.
    private static let separator = "|"

    /// What stands for the American form of a line that is no name.
    private static let noNameMark = "-"

    /// The mark in the American field of a name that was asked three times without an answer.
    internal static let unansweredMark = "?"

    /// How many fields a line has.
    private static let fieldCount = 5

    /// The place of the language among the fields.
    private static let languagePlace = 2

    /// The place of the native spelling among the fields.
    private static let writtenPlace = 3

    /// The place of the native sound among the fields.
    private static let ownPlace = 4

    /// Reads the answer to one name.
    ///
    /// The fields go through the checks of an answer of `world-names` (REQ-ANS-3), so a fault in
    /// the native part costs only that part (D-479).
    ///
    /// - Parameters:
    ///   - line: The answer.
    ///   - name: The name asked.
    /// - Returns: What it says.
    internal static func read(_ line: String, for name: String) -> Self {
        // A run-on line is no answer (P-GEN-13).
        guard line.count <= PipelineConstants.directAnswerCharacters else {
            return .refused
        }
        let fields = line.components(separatedBy: separator).map(\.trimmingSpaces)
        guard fields.count == fieldCount, fields[0] == name else {
            return .refused
        }
        if fields[1] == noNameMark {
            return fields.dropFirst(languagePlace).allSatisfy(\.isEmpty) ? .noName : .refused
        }
        guard !fields[1].isEmpty else {
            return .refused
        }
        var pronunciations: [[String: Any]] = [["ipa": fields[1], "tags": [String]()]]
        let (language, written, own) = (
            fields[languagePlace], fields[writtenPlace], fields[ownPlace]
        )
        if !language.isEmpty, LanguageTag(language)?.languageSubtag != "en" {
            var native: [String: Any] = [
                "lang": language, "label": PronunciationLabel.original.code, "tags": [String](),
            ]
            native["written"] = written.isEmpty ? nil : written
            native["ipa"] = own.isEmpty ? nil : own
            pronunciations.append(native)
        }
        let object: [String: Any] = [
            "spelling": name, "kind": EntryKind.name.code, "prons": pronunciations,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: object),
            let text = String(data: data, encoding: .utf8)
        else {
            return .refused
        }
        let match = GapMatch(key: SpellingKeys.searchKey(name), context: "")
        let record = WorldNameAnswer.record(text) { answer in
            ChunkCheck.record(answer, match: match, kinds: [.name])
        }
        return record.map(Self.record) ?? .refused
    }

    /// The name that a line answers.
    ///
    /// - Parameter line: The answer.
    /// - Returns: Its first field.
    internal static func name(of line: String) -> String {
        (line.components(separatedBy: separator).first ?? "").trimmingSpaces
    }

    /// The language of the native form that a saved line gives.
    ///
    /// - Parameter line: The line, already checked when it was saved.
    /// - Returns: Its tag, or nothing.
    internal static func language(of line: String) -> String {
        let fields = line.components(separatedBy: separator)
        return fields.count == fieldCount ? fields[languagePlace].trimmingSpaces : ""
    }

    /// Whether a saved line gives a pronunciation.
    ///
    /// - Parameter line: The line, already checked when it was saved.
    /// - Returns: False for "no name" and for the line of a name that was never answered.
    internal static func isAnswered(_ line: String) -> Bool {
        let fields = line.components(separatedBy: separator).map(\.trimmingSpaces)
        return fields.count == fieldCount && ![noNameMark, unansweredMark].contains(fields[1])
    }

    /// The line that keeps an answer, with only what passed the checks.
    ///
    /// - Parameter name: The name asked.
    /// - Returns: The line, or nil for a refused answer.
    internal func line(for name: String) -> String? {
        switch self {
        case .noName:
            return [name, Self.noNameMark, "", "", ""].joined(separator: Self.separator)

        case .record(let record):
            let american = record.pronunciations.first(where: \.language.isAmericanEnglish)
            let native = record.pronunciations.first { !$0.language.isAmericanEnglish }
            return [
                name, american?.ipa ?? "", native?.language.code ?? "", native?.written?.text ?? "",
                native?.ipa ?? "",
            ]
            .joined(separator: Self.separator)

        case .refused:
            return nil
        }
    }
}
