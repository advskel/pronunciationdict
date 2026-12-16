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

    /// The tokens and what each reads as (`03` §3.5, D-179).
    private static let table: [String: KeySound] = [
        "/&/": .fixed(["æ"]), "/(@)/": .fixed(["ɛ"]), "/A/": .fixed(["ɑ"]), "/eI/": .fixed(["eɪ"]),
        "/E/": .fixed(["ɛ"]), "/i/": .fixed(["i"]), "/I/": .fixed(["ɪ"]), "/aI/": .fixed(["aɪ"]),
        "/Oi/": .fixed(["ɔɪ"]), "//Oi//": .fixed(["ɔɪ"]), "/AU/": .fixed(["aʊ"]),
        "/O/": .fixed(["ɔ"]), "/oU/": .fixed(["oʊ"]), "/u/": .fixed(["u"]), "/U/": .fixed(["ʊ"]),
        "/-/": .fixed(["ə"]), "/ju/": .fixed(["j", "u"]), "/@/": schwa, "/@r/": rColored,
        "/[@]/r": rColored, "/tS/": .fixed(["tʃ"]), "/dZ/": .fixed(["dʒ"]), "/S/": .fixed(["ʃ"]),
        "/Z/": .fixed(["ʒ"]), "/T/": .fixed(["θ"]), "/D/": .fixed(["ð"]), "/N/": .fixed(["ŋ"]),
        "/hw/": .fixed(["w"]), "/j/": .fixed(["j"]), "/z/": .fixed(["z"]), "/x/": .fixed(["k"]),
        "g": .fixed(["ɡ"]), "r": .fixed(["ɹ"]),
    ].merging(RespellingConsonants.plain) { table, _ in table }

    /// The stress marks.
    private static let marks: [Character: Stress] = ["'": .primary, ",": .secondary]

    /// The word separator.
    private static let wordSeparator: Character = "_"

    /// The slash that encloses a symbol.
    private static let slash: Character = "/"

    /// Reads a pronunciation, such as `'/A/k/@/n`.
    ///
    /// - Parameter text: The pronunciation, as the line gives it after the headword.
    /// - Returns: The pronunciation, normalized (REQ-IPA-8).
    /// - Throws: `NotationError.unreadableSymbol` with the token it cannot read, or `.invalid`.
    public static func read(_ text: String) throws(NotationError) -> AmericanIPA {
        let words = try pieces(of: text)
        // D-179: Moby leaves one-syllable words unmarked, so a phrase with no mark at all
        // stresses each of its words of one syllable.
        let marksNothing = words.count > 1 && !words.joined().contains { $0.stress != nil }
        let wordTokens = words.map { word in
            Self.tokens(of: word, stressesOneSyllable: marksNothing)
        }
        do {
            return try AmericanIPA(tokens: wordTokens)
        } catch {
            throw .invalid(error)
        }
    }

    /// Splits a pronunciation into words of sounds and marks.
    ///
    /// - Parameter text: The pronunciation.
    /// - Returns: Each word's pieces in order.
    /// - Throws: `NotationError.unreadableSymbol` with the first token it cannot read.
    private static func pieces(of text: String) throws(NotationError) -> [[MobyPiece]] {
        var words: [[MobyPiece]] = [[]]
        var rest = Substring(text)
        while let first = rest.first {
            if let stress = marks[first] {
                words[words.count - 1].append(MobyPiece(stress: stress))
                rest = rest.dropFirst()
            } else if first == wordSeparator {
                words.append([])
                rest = rest.dropFirst()
            } else if let token = orderedTokens.first(where: { rest.hasPrefix($0.text) }) {
                words[words.count - 1].append(MobyPiece(sound: token.sound))
                rest = rest.dropFirst(token.text.count)
            } else {
                throw .unreadableSymbol(unreadableToken(at: rest))
            }
        }
        return words
    }

    /// The token at the start of text that no row reads: a slashed group, or one character.
    ///
    /// - Parameter text: The rest of the pronunciation.
    /// - Returns: The token, for the count by symbol.
    private static func unreadableToken(at text: Substring) -> String {
        if text.first == slash, let end = text.dropFirst().firstIndex(of: slash) {
            return String(text[...end])
        }
        return text.first.map(String.init) ?? ""
    }

    /// One word's tokens, each stress mark applying to the next vowel.
    ///
    /// - Parameters:
    ///   - word: The word's pieces.
    ///   - stressesOneSyllable: Whether a word of one syllable takes a primary stress (D-179).
    /// - Returns: The tokens.
    private static func tokens(of word: [MobyPiece], stressesOneSyllable: Bool) -> [IPAToken] {
        var result: [IPAToken] = []
        var pending: Stress?
        let vowels = word.compactMap(\.sound).filter(isVowel).count
        if stressesOneSyllable, vowels == 1 {
            pending = .primary
            result.append(.stress(.primary))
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
