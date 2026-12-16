/// Reads Moby Pronunciator's notation into American English IPA (REQ-CONV-5, `03` §3.5).
///
/// Moby writes simple consonants bare and every other symbol between its own pair of slashes, so
/// two in a row are `/eI//S/` and ɔɪ is `//Oi//` (D-179). `'` and `,` mark primary and secondary
/// stress, each applying to the next vowel, and `_` separates words. Any other token, the foreign
/// sounds among them, rejects the pronunciation.
public enum MobyReader {
    /// The tokens of `03` §3.5, longest first, so that a token is never read as part of another.
    private static let orderedTokens: [(text: String, sound: KeySound)] =
        table
        .sorted { lhs, rhs in
            lhs.key.count != rhs.key.count ? lhs.key.count > rhs.key.count : lhs.key < rhs.key
        }
        .map { ($0.key, $0.value) }

    /// `/@/`: ʌ in a stressed syllable and ə otherwise.
    private static let schwa = KeySound.byStress(stressed: "ʌ", unstressed: "ə")

    /// `/@r/` and `/[@]/r`: ɝ in a stressed syllable and ɚ otherwise.
    private static let rColored = KeySound.byStress(stressed: "ɝ", unstressed: "ɚ")

    /// The consonants Moby writes bare, each one letter (`03` §3.5).
    private static let bareLetters: [String: KeySound] = [
        "g": .fixed(["ɡ"]), "r": .fixed(["ɹ"]),
    ].merging(RespellingConsonants.plain) { table, _ in table }

    /// The tokens and what each reads as (`03` §3.5, D-179, D-192).
    private static let table: [String: KeySound] = [
        "/&/": .fixed(["æ"]), "/(@)/": .fixed(["ɛ"]), "/A/": .fixed(["ɑ"]), "/eI/": .fixed(["eɪ"]),
        "/E/": .fixed(["ɛ"]), "/i/": .fixed(["i"]), "/I/": .fixed(["ɪ"]), "/aI/": .fixed(["aɪ"]),
        "/Oi/": .fixed(["ɔɪ"]), "//Oi//": .fixed(["ɔɪ"]), "/AU/": .fixed(["aʊ"]),
        "/O/": .fixed(["ɔ"]), "/oU/": .fixed(["oʊ"]), "/u/": .fixed(["u"]), "/U/": .fixed(["ʊ"]),
        "/-/": .fixed(["ə"]), "/ju/": .fixed(["j", "u"]), "/@/": schwa, "/@r/": rColored,
        "/[@]/r": rColored, "/tS/": .fixed(["tʃ"]), "/dZ/": .fixed(["dʒ"]), "/S/": .fixed(["ʃ"]),
        "/Z/": .fixed(["ʒ"]), "/T/": .fixed(["θ"]), "/D/": .fixed(["ð"]), "/N/": .fixed(["ŋ"]),
        "/hw/": .fixed(["w"]), "/j/": .fixed(["j"]), "/z/": .fixed(["z"]), "/x/": .fixed(["k"]),
        // D-192: the air vowel after /E/ is one vowel, /&//U/ is aʊ, and a bare sh is ʃ.
        "/E//(@)/": .fixed(["ɛ"]), "/&//U/": .fixed(["aʊ"]), "sh": .fixed(["ʃ"]),
    ].merging(bareLetters) { table, _ in table }

    /// The stress marks.
    private static let marks: [Character: Stress] = ["'": .primary, ",": .secondary]

    /// The word separator.
    private static let wordSeparator: Character = "_"

    /// The slash that encloses a symbol.
    private static let slash: Character = "/"

    /// Reads a pronunciation, such as `'/A/k/@/n`.
    ///
    /// - Parameters:
    ///   - text: The pronunciation, as the line gives it after the headword.
    ///   - headword: The line's headword, which tells whether `t/S/` is tʃ or t then ʃ (D-190);
    ///     words may be separated by spaces or by Moby's `_`.
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError.unreadableSymbol` with the token it cannot read, or `.invalid`.
    public static func read(_ text: String, headword: String) throws(NotationError)
        -> AmericanIPA
    {
        let words = try pieces(of: text)
        // D-179, D-191: Moby leaves one-syllable words unmarked, and they are stressed. In a
        // phrase that has a mark elsewhere, such a word takes a secondary stress; alone, or in a
        // phrase with no mark at all, a primary one.
        let hasMark = words.joined().contains { $0.stress != nil }
        let unmarkedStress: Stress = words.count > 1 && hasMark ? .secondary : .primary
        let wordTokens = words.map { word in
            Self.tokens(of: word, unmarkedStress: unmarkedStress)
        }
        do {
            // D-190: t/S/ is tʃ unless the headword spells t before sh.
            return try AmericanIPA(tokens: Affricates.joined(wordTokens, spelling: headword))
        } catch {
            throw .invalid(error)
        }
    }

    /// Splits a pronunciation into words of sounds and marks.
    ///
    /// A consonant letter written twice, with at most stress marks between, is one sound
    /// (D-192): *donna* `'d/O/nn/A/`, *Herrera* `/E/r'r/E/r/A/`.
    ///
    /// - Parameter text: The pronunciation.
    /// - Returns: Each word's pieces in order.
    /// - Throws: `NotationError.unreadableSymbol` with the first token it cannot read.
    private static func pieces(of text: String) throws(NotationError) -> [[MobyPiece]] {
        var words: [[MobyPiece]] = [[]]
        var rest = Substring(text)
        // The bare consonant letter read last, while only stress marks have followed it.
        var lastLetter: String?
        while let first = rest.first {
            if let stress = marks[first] {
                words[words.count - 1].append(MobyPiece(stress: stress))
                rest = rest.dropFirst()
            } else if first == wordSeparator {
                words.append([])
                lastLetter = nil
                rest = rest.dropFirst()
            } else if let token = orderedTokens.first(where: { rest.hasPrefix($0.text) }) {
                if token.text != lastLetter {
                    words[words.count - 1].append(MobyPiece(sound: token.sound))
                }
                lastLetter = bareLetters[token.text] == nil ? nil : token.text
                rest = rest.dropFirst(token.text.count)
            } else {
                throw .unreadableSymbol(unreadableToken(at: rest))
            }
        }
        return words
    }

    /// The token at the start of text that no row reads: a slashed group, or one character.
    ///
    /// A slashed group that only begins a token, as `/[@]/` begins `/[@]/r`, is named with the
    /// character after it, so that `/[@]/R` is counted, not the valid `/[@]/` (R2-23).
    ///
    /// - Parameter text: The rest of the pronunciation.
    /// - Returns: The token, for the count by symbol.
    private static func unreadableToken(at text: Substring) -> String {
        guard text.first == slash, let end = text.dropFirst().firstIndex(of: slash) else {
            return text.first.map(String.init) ?? ""
        }
        let group = text[...end]
        let beginsToken = table.keys.contains { $0.count > group.count && $0.hasPrefix(group) }
        let next = text.index(after: end)
        if beginsToken, next < text.endIndex {
            return String(text[...next])
        }
        return String(group)
    }

    /// One word's tokens, each stress mark applying to the next vowel.
    ///
    /// - Parameters:
    ///   - word: The word's pieces.
    ///   - unmarkedStress: The stress an unmarked word of one syllable takes (D-179, D-191).
    /// - Returns: The tokens.
    private static func tokens(of word: [MobyPiece], unmarkedStress: Stress) -> [IPAToken] {
        var result: [IPAToken] = []
        var pending: Stress?
        let vowels = word.compactMap(\.sound).filter(isVowel).count
        if vowels == 1, !word.contains(where: { $0.stress != nil }) {
            pending = unmarkedStress
            result.append(.stress(unmarkedStress))
        }
        for piece in word {
            if let stress = piece.stress {
                pending = stress
                result.append(.stress(stress))
            } else if let sound = piece.sound {
                let isStressed = pending != nil
                if isVowel(sound) {
                    pending = nil
                }
                result += sound.phonemes(isStressed: isStressed).map(IPAToken.phoneme)
            }
        }
        return result
    }

    /// Whether a sound is a vowel.
    ///
    /// - Parameter sound: The sound.
    /// - Returns: True when it holds a vowel.
    private static func isVowel(_ sound: KeySound) -> Bool {
        sound.phonemes(isStressed: true).contains(where: AmericanIPA.isVowel)
    }
}
