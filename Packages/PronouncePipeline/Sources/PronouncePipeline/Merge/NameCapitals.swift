import PronounceKit

/// Capitalizes a `name` that no case-aware source spells (REQ-MRG-8, D-107, P-ENT-7).
internal enum NameCapitals {
    /// The characters a name's words are split at: spaces and hyphens.
    private static let separators: Set<Character> = [" ", "-"]

    /// The name with a capital for the first letter of each word and for the letter after a
    /// prefix of P-ENT-7: *adams* gives *Adams*, *o'neal* *O'Neal*, *mcadams* *McAdams*.
    ///
    /// - Parameter spelling: The spelling in small letters.
    /// - Returns: The capitalized spelling.
    internal static func capitalized(_ spelling: String) -> String {
        var result = ""
        var word: [Character] = []
        for character in spelling {
            if separators.contains(character) {
                result += capitalizedWord(word)
                result.append(character)
                word = []
            } else {
                word.append(character)
            }
        }
        return result + capitalizedWord(word)
    }

    /// One word with its capitals.
    ///
    /// - Parameter word: The word's characters.
    /// - Returns: The word with its first letter, and the letter after a prefix, in capitals.
    private static func capitalizedWord(_ word: [Character]) -> String {
        var letters = word.map(String.init)
        guard !letters.isEmpty else {
            return ""
        }
        letters[0] = letters[0].uppercased()
        // A prefix is matched with any apostrophe of P-KEY-2, written `'` as a merge key writes
        // it (REQ-KEY-4): `PronounceKit` knows which they are (REQ-PIPE-4).
        let plain = SpellingKeys.plainApostrophes(String(word)).lowercased()
        let prefixes = PipelineConstants.namePrefixesAtStart + [PipelineConstants.namePrefixMc]
        if let prefix = prefixes.first(where: { plain.hasPrefix($0) }),
            letters.count > prefix.count
        {
            letters[prefix.count] = letters[prefix.count].uppercased()
        }
        return letters.joined()
    }
}
