import Foundation
import PronounceKit

/// Reads one form of a reference into American English IPA by the symbols of its table
/// (REQ-EVAL-7).
internal struct ReferenceNotation: Sendable {
    /// What separates the phonemes of a symbol in the table, and the words of a form.
    private static let space: Character = " "

    /// The symbols and marks, the longest first, so that a digraph is read before its letters.
    private let symbols: [(text: [Unicode.Scalar], piece: ReferencePiece)]

    /// The phonemes that are a syllable by themselves between consonants or at a word's end.
    private let syllabic: Set<String>

    /// Makes a notation from a table's lines.
    ///
    /// - Parameters:
    ///   - values: Every directive's lines, each its values.
    ///   - path: The table's path, for errors.
    /// - Throws: `PipelineError.unreadableFile` when a symbol's phonemes are not of REQ-IPA-1.
    internal init(values: [ReferenceDirective: [[String]]], path: String) throws(PipelineError) {
        var read: [(text: [Unicode.Scalar], piece: ReferencePiece)] = []
        for fields in values[.symbol] ?? [] {
            let phonemes = fields[1].split(separator: Self.space).map(String.init)
            for phoneme in phonemes where !Self.isPhoneme(phoneme) {
                throw .unreadableFile(file: path, reason: "\(phoneme) is no phoneme of REQ-IPA-1")
            }
            read.append((Self.scalars(fields[0]), .phonemes(phonemes)))
        }
        let marks: [(ReferenceDirective, ReferenceMark)] = [
            (.primary, .primary), (.secondary, .secondary), (.either, .either),
            (.ignore, .ignored),
        ]
        for (directive, mark) in marks {
            read += (values[directive] ?? []).map { (Self.scalars($0[0]), .mark(mark)) }
        }
        for fields in values[.optional] ?? [] {
            read.append((Self.scalars(fields[0]), .mark(.opening)))
            read.append((Self.scalars(fields[1]), .mark(.closing)))
        }
        read.append((Self.scalars(String(Self.space)), .space))
        symbols = read.sorted { $0.text.count > $1.text.count }
        syllabic = Set((values[.syllabic] ?? []).compactMap(\.first))
    }

    /// A text's code points, its accents composed, so that a table and a reference written either
    /// way agree.
    ///
    /// - Parameter text: The text.
    /// - Returns: The code points.
    private static func scalars(_ text: String) -> [Unicode.Scalar] {
        Array(text.precomposedStringWithCanonicalMapping.unicodeScalars)
    }

    /// Whether a text is a phoneme of REQ-IPA-1: a vowel, or a consonant, which makes a valid
    /// pronunciation before a vowel.
    ///
    /// - Parameter text: The text.
    /// - Returns: True when it is.
    private static func isPhoneme(_ text: String) -> Bool {
        AmericanIPA.isVowel(text)
            || (try? AmericanIPA(tokens: [[.phoneme(text), .phoneme("ə")]])) != nil
    }

    /// Every reading of pieces with optional parts, with each part before without it.
    ///
    /// - Parameter pieces: The pieces.
    /// - Returns: The readings; none when a part is nested or not closed, or there are more than
    ///   `PipelineConstants.mostOptionalReferenceParts`.
    private static func readings(of pieces: [ReferencePiece]) -> [[ReferencePiece]] {
        let parts = pieces.count { $0 == .mark(.opening) }
        guard parts <= PipelineConstants.mostOptionalReferenceParts else {
            return []
        }
        var readings: [[ReferencePiece]] = [[]]
        var part: [ReferencePiece] = []
        var isInPart = false
        for piece in pieces {
            switch piece {
            case .mark(.opening) where !isInPart:
                isInPart = true

            case .mark(.closing) where isInPart:
                readings = readings.flatMap { [$0 + part, $0] }
                part = []
                isInPart = false

            case .mark(.opening), .mark(.closing):
                return []

            default:
                if isInPart {
                    part.append(piece)
                } else {
                    readings = readings.map { $0 + [piece] }
                }
            }
        }
        return isInPart ? [] : readings
    }

    /// Whether a phoneme is a consonant beside which another can be a syllable.
    ///
    /// - Parameter phoneme: The phoneme.
    /// - Returns: False for a vowel, ɹ, l, w, and j.
    private static func isObstructing(_ phoneme: String) -> Bool {
        !AmericanIPA.isVowel(phoneme) && !PipelineConstants.neverBeforeSyllabic.contains(phoneme)
    }

    /// Whether a word's rest begins with such a consonant, or is empty.
    ///
    /// - Parameter rest: The tokens after a consonant.
    /// - Returns: True when no vowel, ɹ, l, w, or j comes next.
    private static func isBeforeConsonant(_ rest: ArraySlice<IPAToken>) -> Bool {
        for token in rest {
            if case .phoneme(let next) = token {
                return isObstructing(next)
            }
        }
        return true
    }

    /// Reads a form.
    ///
    /// - Parameter form: The form, whole.
    /// - Returns: Its pronunciations in General American form, each once; none when a symbol is
    ///   not in the table or no reading is a valid pronunciation.
    internal func sounds(of form: String) -> [AmericanIPA] {
        var sounds: [AmericanIPA] = []
        for reading in Self.readings(of: pieces(of: form)) {
            if let sound = try? AmericanIPA(tokens: tokens(of: reading)), !sounds.contains(sound) {
                sounds.append(sound)
            }
        }
        return sounds
    }

    /// Splits a form into its symbols and marks.
    ///
    /// - Parameter form: The form.
    /// - Returns: The pieces, without the marks that say nothing, or none when some text is not in
    ///   the table.
    private func pieces(of form: String) -> [ReferencePiece] {
        var rest = Self.scalars(form)[...]
        var pieces: [ReferencePiece] = []
        while !rest.isEmpty {
            guard let symbol = symbols.first(where: { rest.starts(with: $0.text) }) else {
                return []
            }
            if symbol.piece != .mark(.ignored) {
                pieces.append(symbol.piece)
            }
            rest = rest.dropFirst(symbol.text.count)
        }
        return pieces
    }

    /// Turns a reading into the tokens of each word.
    ///
    /// - Parameter reading: The pieces, without optional parts.
    /// - Returns: The tokens.
    private func tokens(of reading: [ReferencePiece]) -> [[IPAToken]] {
        let stresses = reading.indices.filter { index in
            [.mark(.primary), .mark(.secondary), .mark(.either)].contains(reading[index])
        }
        var words: [[IPAToken]] = [[]]
        for (index, piece) in reading.enumerated() {
            switch piece {
            case .phonemes(let phonemes):
                words[words.count - 1] += phonemes.map(IPAToken.phoneme)

            case .space:
                words.append([])

            case .mark(.primary):
                words[words.count - 1].append(.stress(.primary))

            case .mark(.either) where index == stresses.last:
                words[words.count - 1].append(.stress(.primary))

            case .mark:
                words[words.count - 1].append(.stress(.secondary))
            }
        }
        return words.map(withSyllabicConsonants)
    }

    /// Gives a consonant that is a syllable by itself its ə (*button* written with no vowel
    /// before its n).
    ///
    /// It is one when it follows a consonant other than ɹ, l, w, and j, with no stress mark
    /// between, and no vowel, ɹ, l, w, or j follows it.
    ///
    /// - Parameter word: One word's tokens.
    /// - Returns: The tokens, with the ə.
    private func withSyllabicConsonants(_ word: [IPAToken]) -> [IPAToken] {
        guard !syllabic.isEmpty else {
            return word
        }
        var result: [IPAToken] = []
        for (index, token) in word.enumerated() {
            if case .phoneme(let phoneme) = token, syllabic.contains(phoneme),
                case .phoneme(let before) = result.last ?? .stress(.unstressed),
                Self.isObstructing(before), Self.isBeforeConsonant(word[(index + 1)...])
            {
                result.append(.phoneme("ə"))
            }
            result.append(token)
        }
        return result
    }
}
