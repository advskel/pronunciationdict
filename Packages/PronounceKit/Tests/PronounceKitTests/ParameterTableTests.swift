import Foundation
import Testing

@testable import PronounceKit

/// Tests of the spec's parameter lists against the constants (REQ-ARCH-6, R8-24).
///
/// The lists of `00-parameters.md` that decide what a card says are read from the real file. A rule
/// that is written twice and checked against itself would pass a change of either.
internal struct ParameterTableTests {
    /// A rank of P-WF-5: a numeral, the word of its place, and the sound of "the" and the word.
    internal struct Rank: Sendable {
        /// The Roman numeral.
        internal let numeral: String
        /// The ordinal word.
        internal let word: String
        /// The sound.
        internal let sound: String
    }

    /// The file `00-parameters.md`, found from this file's place in the repository.
    private static let parameters = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("docs/spec/00-parameters.md")

    /// P-WF-5's sounds, written out: the numerals I to XXIII, each with its rank and its sound.
    internal static let ranks: [Rank] = [
        Rank(numeral: "I", word: "First", sound: "ðə ˈfɝst"),
        Rank(numeral: "II", word: "Second", sound: "ðə ˈsɛkənd"),
        Rank(numeral: "III", word: "Third", sound: "ðə ˈθɝd"),
        Rank(numeral: "IV", word: "Fourth", sound: "ðə ˈfɔɹθ"),
        Rank(numeral: "V", word: "Fifth", sound: "ðə ˈfɪfθ"),
        Rank(numeral: "VI", word: "Sixth", sound: "ðə ˈsɪksθ"),
        Rank(numeral: "VII", word: "Seventh", sound: "ðə ˈsɛvənθ"),
        Rank(numeral: "VIII", word: "Eighth", sound: "ði ˈeɪtθ"),
        Rank(numeral: "IX", word: "Ninth", sound: "ðə ˈnaɪnθ"),
        Rank(numeral: "X", word: "Tenth", sound: "ðə ˈtɛnθ"),
        Rank(numeral: "XI", word: "Eleventh", sound: "ði ɪˈlɛvənθ"),
        Rank(numeral: "XII", word: "Twelfth", sound: "ðə ˈtwɛlfθ"),
        Rank(numeral: "XIII", word: "Thirteenth", sound: "ðə ˌθɝˈtinθ"),
        Rank(numeral: "XIV", word: "Fourteenth", sound: "ðə ˌfɔɹˈtinθ"),
        Rank(numeral: "XV", word: "Fifteenth", sound: "ðə ˌfɪfˈtinθ"),
        Rank(numeral: "XVI", word: "Sixteenth", sound: "ðə ˌsɪkˈstinθ"),
        Rank(numeral: "XVII", word: "Seventeenth", sound: "ðə ˌsɛvənˈtinθ"),
        Rank(numeral: "XVIII", word: "Eighteenth", sound: "ði ˌeɪˈtinθ"),
        Rank(numeral: "XIX", word: "Nineteenth", sound: "ðə ˌnaɪnˈtinθ"),
        Rank(numeral: "XX", word: "Twentieth", sound: "ðə ˈtwɛntiəθ"),
        Rank(numeral: "XXI", word: "Twenty-first", sound: "ðə ˌtwɛntiˈfɝst"),
        Rank(numeral: "XXII", word: "Twenty-second", sound: "ðə ˌtwɛntiˈsɛkənd"),
        Rank(numeral: "XXIII", word: "Twenty-third", sound: "ðə ˌtwɛntiˈθɝd"),
    ]

    /// The text of a parameter's last column.
    ///
    /// - Parameter parameter: The parameter's ID, such as `P-WF-4`.
    /// - Returns: The cell's text.
    /// - Throws: An error when the file cannot be read or has no row for the ID.
    private static func value(of parameter: String) throws -> String {
        let text = try String(contentsOf: parameters, encoding: .utf8)
        let row = try #require(
            text.split(separator: "\n").first { $0.hasPrefix("| \(parameter) | ") })
        let cells = row.dropFirst(2).dropLast(2).components(separatedBy: " | ")
        return try #require(cells.last)
    }

    /// A list written as words with commas between them.
    ///
    /// - Parameter text: The text.
    /// - Returns: The words, in order.
    private static func words(_ text: some StringProtocol) -> [String] {
        text.components(separatedBy: ", ").map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// The pieces of a list of the letters' names: cut at each semicolon and at each comma that is
    /// not inside brackets.
    ///
    /// - Parameter text: The text.
    /// - Returns: The pieces, in order, without a leading "or ".
    private static func pieces(_ text: String) -> [String] {
        var pieces: [String] = []
        var current = ""
        var depth = 0
        for character in text {
            switch character {
            case "(":
                depth += 1
                current.append(character)

            case ")":
                depth -= 1
                current.append(character)

            case ";", ",":
                if depth == 0 {
                    pieces.append(current)
                    current = ""
                } else {
                    current.append(character)
                }

            default:
                current.append(character)
            }
        }
        pieces.append(current)
        return pieces.map { piece in
            let trimmed = piece.trimmingCharacters(in: .whitespaces)
            return trimmed.hasPrefix("or ") ? String(trimmed.dropFirst(3)) : trimmed
        }
    }

    /// The names of the letters, as P-CONV-3 writes them: the sounds of each, without stress
    /// marks.
    ///
    /// - Parameter text: P-CONV-3's text.
    /// - Returns: The sounds of each letter, digit, or ampersand.
    private static func letterSounds(_ text: String) -> [Character: Set<String>] {
        var sounds: [Character: Set<String>] = [:]
        var letter: Character?
        for piece in pieces(text) {
            // "w ˈdʌbəlju or a shorter form of it (ˈdʌbəljə, ˈdʌbəju)" and "0 ˈzɪɹoʊ or oʊ".
            let parts = piece.components(separatedBy: " or ")
            var heard: [String] = []
            for (place, part) in parts.enumerated() {
                if let open = part.firstIndex(of: "("), let close = part.firstIndex(of: ")") {
                    heard += words(part[part.index(after: open)..<close])
                } else if place == 0, let space = part.firstIndex(of: " ") {
                    letter = part.first
                    heard.append(String(part[part.index(after: space)...]))
                } else {
                    heard.append(part)
                }
            }
            if let letter {
                sounds[letter, default: []].formUnion(
                    heard.map { $0.replacingOccurrences(of: "ˈ", with: "") })
            }
        }
        return sounds
    }

    @Test
    internal func `P-CONV-3 the names of the letters are the spec's, each letter, digit, and sign`()
        throws
    {
        let spec = Self.letterSounds(try Self.value(of: "P-CONV-3"))
        #expect(spec.count == 37)
        #expect(Set(spec.keys) == Set(KitConstants.letterNames.keys))
        for (letter, variants) in KitConstants.letterNames {
            let own = variants.map { $0.joined() }
            #expect(Set(own) == spec[letter], "\(letter)")
            #expect(own.count == spec[letter]?.count, "\(letter)")
        }
    }

    @Test
    internal func `P-WF-4 the little words and the words that are names first are the spec's`()
        throws
    {
        let text = try Self.value(of: "P-WF-4")
        let little = try #require(text.split(separator: ";").first)
        #expect(Set(Self.words(little)) == KitConstants.littleWords)
        #expect(Self.words(little).count == KitConstants.littleWords.count)
        let first = try #require(text.range(of: "never the last word, and "))
        let end = try #require(text.range(of: " not where they open"))
        let opening = text[first.upperBound..<end.lowerBound].replacingOccurrences(
            of: ", and ", with: ", ")
        #expect(Set(Self.words(opening)) == KitConstants.namesWhenFirst)
        #expect(Self.words(opening).count == KitConstants.namesWhenFirst.count)
    }

    @Test
    internal func `P-MRG-1 the contractions are the spec's`() throws {
        let spec = Self.words(try Self.value(of: "P-MRG-1"))
        #expect(spec.count == 14)
        #expect(Set(spec) == KitConstants.contractions)
        #expect(KitConstants.contractions.count == spec.count)
    }

    @Test
    internal func `P-CONF-3 the pinyin table's confidence is the spec's`() throws {
        let text = try Self.value(of: "P-CONF-3")
        let family = try #require(text.split(separator: ";").first { $0.contains("`pinyin`") })
        let number = try #require(family.split(separator: " ").last.flatMap { Double($0) })
        #expect(KitConstants.pinyinConfidence == number)
        // The guess of an unknown word carries it (REQ-WF-7).
        let guess = try #require(PinyinReading.guess(of: "Zhenyi"))
        #expect(guess.pronunciations.map(\.confidence) == [number])
    }

    @Test(arguments: ranks)
    internal func `P-WF-5 each rank has its word and sound`(expected: Rank) throws {
        let words = NameWord.words(of: "Henry \(expected.numeral)")
        let rank = try #require(NameNumeral(at: 1, of: words), "\(expected.numeral)")
        #expect(rank.text == "the \(expected.word)")
        #expect(rank.sound == expected.sound)
    }

    @Test
    internal func `P-WF-5 there are 23 ranks, the first and last of the spec's words`() throws {
        #expect(Self.ranks.count == 23)
        #expect(KitConstants.ordinals.count == Self.ranks.count)
        #expect(Self.ranks.map(\.word) == KitConstants.ordinals.map(\.word))
        let text = try Self.value(of: "P-WF-5")
        #expect(text.contains("I to XXIII"))
        #expect(text.contains("\"the First\" to \"the Twenty-third\""))
    }
}
