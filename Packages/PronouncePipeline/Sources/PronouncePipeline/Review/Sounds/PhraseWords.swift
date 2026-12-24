import PronounceKit

/// How the words of a phrase are said alone, which tells where Moby, the only source of about
/// 72,000 phrases, says one as nobody does: *best man* with MAHN, *feel fine* with FEEN
/// (REQ-REV-15, D-466).
internal struct PhraseWords: Sendable {
    /// What stands between two words of a phrase.
    private static let separators: Set<Character> = [" ", "-"]

    /// The sounds of each ordinary word, by its spelling in small letters.
    private let words: [String: [AmericanIPA]]

    /// The sounds of each word and name, by the same.
    private let all: [String: [AmericanIPA]]

    /// Reads how each word is said alone, by every source but Moby.
    ///
    /// - Parameter entries: The dictionary's entries.
    internal init(_ entries: [Entry]) {
        var ordinary: [String: [AmericanIPA]] = [:]
        var every: [String: [AmericanIPA]] = [:]
        for entry in entries where !entry.spelling.contains(where: Self.separators.contains) {
            let sounds = entry.pronunciations.filter { !$0.isMobysAlone }.compactMap(\.americanIPA)
            let key = entry.spelling.lowercased()
            every[key, default: []] += sounds
            if entry.kind == .word {
                ordinary[key, default: []] += sounds
            }
        }
        words = ordinary
        all = every
    }

    /// The text of a word's sound as a phrase has it: a lone syllable takes the phrase's mark.
    ///
    /// - Parameters:
    ///   - sound: The sound of the word alone.
    ///   - said: The word in the phrase.
    /// - Returns: The text.
    private static func text(of sound: AmericanIPA, marked said: String) -> String {
        guard sound.syllableCounts == [1], let mark = said.first, "ˈˌ".contains(mark) else {
            return sound.text
        }
        return String(mark) + sound.text
    }

    /// The ways to say a phrase whose first sound only Moby gives, with each word that Moby says as
    /// no other source says it alone said as one of them does.
    ///
    /// - Parameter entry: The phrase's entry.
    /// - Returns: The ways; none where another source gives the sound, where its words cannot be
    ///   told apart, or where each word is said as it is alone.
    internal func usualSounds(of entry: Entry) -> [AmericanIPA] {
        guard let first = entry.firstSound, first.isMobysAlone, let ipa = first.americanIPA else {
            return []
        }
        let spelled = entry.spelling.split(whereSeparator: Self.separators.contains)
        let said = ipa.text.split(separator: " ").map(String.init)
        guard spelled.count > 1, spelled.count == said.count else {
            return []
        }
        var ways = [""]
        var isOtherwise = false
        for (index, word) in spelled.enumerated() {
            var texts = [said[index]]
            // A word in small letters is no name: *fine* is not said as the surname is.
            let known = word.first?.isUppercase == true ? all : words
            if let alone = known[word.lowercased()], !alone.isEmpty,
                let own = ipa.word(at: index), !alone.contains(where: own.isListed)
            {
                texts = alone.map { Self.text(of: $0, marked: said[index]) }
                isOtherwise = true
            }
            ways = ways.flatMap { way in texts.map { way.isEmpty ? $0 : "\(way) \($0)" } }
        }
        return isOtherwise ? ways.compactMap { try? AmericanIPA($0) } : []
    }
}
