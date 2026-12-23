import Foundation
import PronounceKit

/// Reads the rows of a reference by its table (REQ-EVAL-7).
///
/// A partial form is completed from the form before it, or left out; forms marked as another
/// country's, forms in shorthand, and forms that give only part of a phrase are left out.
internal struct ReferenceReader {
    /// The reference's table.
    internal let table: ReferenceTable

    /// The label of a group, without its parentheses, and the text before it.
    ///
    /// - Parameter group: The group's text.
    /// - Returns: Both, or nil when no parentheses end it.
    private static func trailingLabel(of group: String) -> (text: String, label: String)? {
        guard group.hasSuffix(")") else {
            return nil
        }
        var depth = 0
        for index in group.indices.reversed() {
            if group[index] == ")" {
                depth += 1
            } else if group[index] == "(" {
                depth -= 1
            }
            if depth == 0 {
                let inside = group[group.index(after: index)...].dropLast()
                return (group[..<index].trimmingSpaces, String(inside))
            }
        }
        return nil
    }

    /// Splits text at each of some separators.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - separators: The separators.
    /// - Returns: The parts, in order.
    private static func split(_ text: String, at separators: [String]) -> [String] {
        separators.reduce(into: [text]) { parts, separator in
            parts = parts.flatMap { $0.components(separatedBy: separator) }
        }
    }

    /// Reads the reference's text.
    ///
    /// - Parameter text: The text, a headword and its pronunciations to a line, separated by a
    ///   tab.
    /// - Returns: The rows in order, those of affixes left out, and those without a whole sound
    ///   kept, for the headwords the dictionary lacks.
    internal func rows(of text: String) -> [ReferenceRow] {
        text.fileLines.compactMap { line -> ReferenceRow? in
            guard !line.hasPrefix(PipelineConstants.referenceCommentMark),
                let tab = line.firstIndex(of: "\t")
            else {
                return nil
            }
            return row(
                headword: String(line[..<tab]).precomposedStringWithCanonicalMapping,
                sounds: String(line[line.index(after: tab)...])
                    .precomposedStringWithCanonicalMapping)
        }
    }

    /// Reads one row.
    ///
    /// - Parameters:
    ///   - headword: The headword.
    ///   - sounds: Its pronunciations.
    /// - Returns: The row, or nil for an affix or a headword that folds to nothing.
    private func row(headword: String, sounds: String) -> ReferenceRow? {
        let isAffix = table.texts(.partial).contains { mark in
            headword.hasPrefix(mark) || headword.hasSuffix(mark)
        }
        guard !isAffix else {
            return nil
        }
        var spelling = headword
        var about: String?
        for mark in table.texts(.about) {
            if let found = headword.range(of: mark) {
                spelling = headword[..<found.lowerBound].trimmingSpaces
                about = headword[found.upperBound...].trimmingSpaces
            }
        }
        let groups = Self.split(sounds, at: table.texts(.groups))
            .map { group(of: $0.trimmingSpaces, spelling: spelling) }
        let row = ReferenceRow(
            spelling: spelling, about: about, groups: groups.filter { !$0.sounds.isEmpty })
        return row.key.isEmpty ? nil : row
    }

    /// Reads one group: its label and its sounds.
    ///
    /// - Parameters:
    ///   - text: The group's text.
    ///   - spelling: The row's spelling.
    /// - Returns: The group.
    private func group(of text: String, spelling: String) -> ReferenceGroup {
        var forms = text
        var labels: Set<ReferenceLabel> = []
        if let trailing = Self.trailingLabel(of: text) {
            // A number tells two words of one part of speech apart: "noun (2)".
            labels = Set(
                trailing.label.components(separatedBy: ",").compactMap { part in
                    let name = part.trimmingSpaces
                    return table.labels[Self.trailingLabel(of: name)?.text ?? name]
                })
            if !labels.isEmpty {
                forms = trailing.text
            }
        }
        for cut in table.texts(.cut) {
            forms = forms.components(separatedBy: cut).first ?? forms
        }
        let wordCount = spelling.split(separator: " ").count
        var sounds: [AmericanIPA] = []
        for form in wholeForms(of: forms) {
            for sound in table.notation.sounds(of: form) where !sounds.contains(sound) {
                let isHalfGiven =
                    (table.separatesWords && sound.phonemesByWord.count != wordCount)
                    || WiktionaryPhrase.isPartial(sound, of: spelling)
                if !isHalfGiven {
                    sounds.append(sound)
                }
            }
        }
        return ReferenceGroup(labels: labels, sounds: sounds)
    }

    /// The forms of a group, each whole.
    ///
    /// - Parameter text: The group's text, without its label.
    /// - Returns: The forms, partial ones completed.
    private func wholeForms(of text: String) -> [String] {
        let shorthand = table.texts(.reject)
        let skipped = Set(table.texts(.skip))
        var whole: String?
        var forms: [String] = []
        for segment in Self.split(text, at: table.texts(.segments)) {
            for variant in variants(of: beforeForeign(segment)) {
                let words = variant.split(separator: " ").map(String.init)
                guard !variant.isEmpty, !shorthand.contains(where: variant.contains),
                    skipped.isDisjoint(with: words)
                else {
                    continue
                }
                guard isPartial(variant) else {
                    whole = variant
                    forms.append(variant)
                    continue
                }
                if let whole, let completed = completed(variant, from: whole) {
                    forms.append(completed)
                }
            }
        }
        return forms
    }

    /// A segment up to the first word that marks another country's form.
    ///
    /// - Parameter segment: The segment.
    /// - Returns: The segment before it.
    private func beforeForeign(_ segment: String) -> String {
        let padded = " " + segment + " "
        let found = table.texts(.foreign).compactMap { word in
            padded.range(of: " " + word + " ")?.lowerBound
        }
        return found.min().map { String(padded[..<$0]) } ?? segment
    }

    /// The forms of a segment.
    ///
    /// - Parameter segment: The segment.
    /// - Returns: The forms, whole or partial.
    private func variants(of segment: String) -> [String] {
        let between = Set(table.texts(.between))
        return Self.split(segment, at: table.texts(.variants)).flatMap { part in
            part.split(separator: " ")
                .split { between.contains(String($0)) }
                .map { $0.joined(separator: " ") }
        }
    }

    /// Whether a form leaves out its beginning or its end.
    ///
    /// - Parameter form: The form.
    /// - Returns: True when it begins or ends with the table's mark.
    private func isPartial(_ form: String) -> Bool {
        table.texts(.partial).contains { form.hasPrefix($0) || form.hasSuffix($0) }
    }

    /// Completes a partial form with the syllables of the whole form before it.
    ///
    /// - Parameters:
    ///   - form: The partial form.
    ///   - whole: The whole form.
    /// - Returns: The whole form with as many syllables replaced as the partial one gives, or nil
    ///   when both its ends are left out or the whole form has too few syllables.
    private func completed(_ form: String, from whole: String) -> String? {
        guard let mark = table.texts(.partial).first, let joint = table.texts(.syllables).first,
            form.hasPrefix(mark) != form.hasSuffix(mark)
        else {
            return nil
        }
        let syllables = whole.components(separatedBy: joint)
        let isEnd = form.hasPrefix(mark)
        let given = String(isEnd ? form.dropFirst(mark.count) : form.dropLast(mark.count))
            .components(separatedBy: joint)
        guard given.count < syllables.count else {
            return nil
        }
        let completed =
            isEnd
            ? syllables.dropLast(given.count) + given : given + syllables.dropFirst(given.count)
        return completed.joined(separator: joint)
    }
}
