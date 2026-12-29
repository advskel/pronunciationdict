import Foundation
import PronounceKit

/// The test of full names: foreign people as the VOA guide says them (REQ-GEN-13, D-495).
internal struct ForeignPeople {
    /// The marks of stress.
    private static let stresses: Set<Character> = ["ˈ", "ˌ"]

    /// The people, each with the guide's sounds of the whole name.
    internal let items: [ForeignNames.Item]

    /// Wraps people.
    ///
    /// - Parameter items: The people.
    internal init(items: [ForeignNames.Item]) {
        self.items = items
    }

    /// Reads the test.
    ///
    /// - Parameter root: The repository's folder.
    /// - Throws: `PipelineError` when the file is missing or broken.
    internal init(root: URL) throws(PipelineError) {
        let path = PipelineConstants.foreignPeoplePath
        items = try CategoryLines.read(root.appendingPathComponent(path), path: path)
    }

    /// A word of a name as it is said alone: without a stress when it has one syllable, and with
    /// its last stress as the main one when it has none.
    ///
    /// - Parameter word: The word's sound.
    /// - Returns: The sound, or nil when it is not American IPA.
    private static func alone(_ word: Substring) -> AmericanIPA? {
        if let bare = try? AmericanIPA(String(word.filter { !stresses.contains($0) })) {
            return bare
        }
        var letters = Array(word)
        if !letters.contains("ˈ"), let last = letters.lastIndex(of: "ˌ") {
            letters[last] = "ˈ"
        }
        return try? AmericanIPA(String(letters))
    }

    /// The sounds of a word without its marks of stress.
    ///
    /// - Parameter word: The word's sound.
    /// - Returns: The sound, which is the same for a guide that marks no stress and an answer
    ///   that does.
    private static func plain(_ word: Substring) -> String {
        String(word.filter { !stresses.contains($0) })
    }

    /// Whether an answer for a word is close to what the guides say of it.
    ///
    /// A word of the guide's with more than one syllable and no mark of stress at all is no
    /// American IPA, so it is compared by its sounds alone: the answer's, whatever its stress, must
    /// be the same (R8-44).
    ///
    /// - Parameters:
    ///   - answer: The answer's word.
    ///   - words: The guides' words for the same place.
    /// - Returns: True when it is close to one of them.
    private static func isClose(_ answer: Substring, to words: [Substring]) -> Bool {
        let sounds = words.compactMap(alone)
        if let heard = alone(answer), !sounds.isEmpty,
            PronunciationScore(answer: heard, accepted: sounds).isClose
        {
            return true
        }
        return words.contains { word in
            alone(word) == nil && !word.contains(where: stresses.contains)
                && plain(word) == plain(answer)
        }
    }

    /// Scores answers word by word, since a guide and the model often differ in one word only.
    ///
    /// - Parameter lines: Answers in the short form.
    /// - Returns: The lines to print: the totals, then each name with a word that is not close.
    internal func score(_ lines: [String]) -> [String] {
        var answers: [String: Record] = [:]
        for line in lines {
            let name = ShortAnswer.name(of: line)
            if case .record(let record) = ShortAnswer.read(line, for: name) {
                answers[name] = record
            }
        }
        var (words, close, whole) = (0, 0, 0)
        var others: [String] = []
        for item in items {
            let said = answers[item.spelling]?.pronunciations.first?.ipa ?? ""
            let parts = said.split(separator: " ")
            let accepted = item.accepted.map { $0.split(separator: " ") }
            let count = item.spelling.split(separator: " ").count
            let right =
                parts.count != count
                ? 0
                : parts.indices.count { place in
                    Self.isClose(
                        parts[place],
                        to: accepted.compactMap { $0.count == count ? $0[place] : nil }
                    )
                }
            words += count
            close += right
            if right == count {
                whole += 1
            } else {
                others.append(
                    "\(item.spelling): \(said.isEmpty ? "no answer" : said), "
                        + "not \(item.accepted.joined(separator: ", "))")
            }
        }
        let fewest = PipelineConstants.fewestClosePeopleWords
        return [
            "\(close) of \(words) words close (P-GEN-11: \(fewest)), "
                + "\(whole) of \(items.count) whole names; "
                + (close >= fewest
                    ? "the run may start." : "the run does not start; ask the owner.")
        ] + others
    }
}
