import Foundation

/// What a Japanese sound or a name in Latin letters says, in one plain way of writing it, to tell
/// whether the one is the other's (`05` §3, R8-28).
///
/// Wiktionary gives a word in Chinese characters the sounds of all its readings: 藤本 is the name
/// *Fujimoto* and the word *tōhon*. Both sides are written as the Kunrei romanization writes them,
/// which has one letter for one sound: *shi* and [ɕi] are "si", *cha* and [t͡ɕa̠] are "tya".
public struct JapaneseReading {
    /// The code of Japanese.
    public static let language = "ja"

    /// The macron and the circumflex, which mark a long vowel in Latin letters.
    private static let longMarks: Set<Unicode.Scalar> = ["\u{304}", "\u{302}"]

    /// The nasal vowel's glide, taken apart, which is the sound of ん before a vowel or an s.
    private static let nasalGlide = "\u{270}\u{303}"

    /// What each sound is written as, in the order they are replaced; `ʲ` stands for a y.
    private static let sounds = [
        ("ʑ", "zʲ"), ("ɕ", "sʲ"), ("dz", "z"), ("ts", "t"), ("ɸ", "h"), ("β", "w"), ("ɰ", "w"),
        ("ɴ", "n"), ("ɲ", "nʲ"), ("ŋʲ", "ŋ"), ("ŋk", "nk"), ("ŋɡ", "ng"), ("ŋ", "g"), ("ɡ", "g"),
        ("ɾ", "r"), ("ɯ", "u"), ("ɨ", "u"), ("j", "y"), ("ʲ", "y"),
    ]

    /// What the letters of other romanizations are in this one, in the order they are replaced.
    private static let letters = [
        ("tch", "tty"), ("cch", "tty"), ("ssh", "ssy"), ("tts", "tt"), ("sh", "sy"), ("ch", "ty"),
        ("ts", "t"), ("dj", "zy"), ("dz", "z"), ("jj", "zzy"), ("jy", "zy"), ("j", "zy"),
        ("f", "h"), ("kw", "k"), ("gw", "g"), ("l", "r"),
    ]

    /// The reading, a long vowel written twice.
    private let text: String

    /// The reading without the length of its vowels, which a name in English seldom shows.
    private var short: String {
        text.replacing(/([aiueo])\1+/) { String($0.output.1) }
            .replacing("ou", with: "o")
            .replacing("ei", with: "e")
    }

    /// Reads a sound; nil when it has a letter that Japanese sounds are not written with.
    ///
    /// - Parameter sound: The transcription, with its delimiters.
    private init?(sound: String) {
        // The letter ç would lose its cedilla with the marks.
        var plain = sound.replacing("ç", with: "hʲ").decomposedStringWithCanonicalMapping
            .replacing(Self.nasalGlide, with: "n")
        plain.unicodeScalars.removeAll { scalar in
            !scalar.properties.isAlphabetic && scalar != "ː" && scalar != "ʲ"
        }
        for (symbol, letter) in Self.sounds {
            plain = plain.replacing(symbol, with: letter)
        }
        plain = plain.replacing(/(.)(y?)ː/) { "\($0.output.1)\($0.output.1)\($0.output.2)" }
        guard !plain.isEmpty, plain.allSatisfy({ ("a"..."z").contains($0) }) else {
            return nil
        }
        text = Self.plain(plain)
    }

    /// Reads a name in Latin letters.
    ///
    /// - Parameter spelling: The name.
    private init(spelling: String) {
        var plain = ""
        for scalar in spelling.lowercased().decomposedStringWithCanonicalMapping.unicodeScalars {
            if Self.longMarks.contains(scalar), let vowel = plain.last {
                plain.append(vowel)
            } else if scalar.properties.isAlphabetic {
                plain.unicodeScalars.append(scalar)
            }
        }
        for (other, letter) in Self.letters {
            plain = plain.replacing(other, with: letter)
        }
        text = Self.plain(plain)
    }

    /// The first of a word's sounds that says a name: with its vowels as long as the name's, if one
    /// does; else with vowels of another length; else one that cannot be read.
    ///
    /// - Parameters:
    ///   - transcriptions: The word's transcriptions, with their delimiters.
    ///   - spelling: The name.
    ///   - written: The word; one with Latin letters, such as *CM*, is no romanized name, so its
    ///     first sound is taken.
    /// - Returns: The transcription, or nil when every one plainly says something else.
    public static func choose(
        from transcriptions: [String], saying spelling: String, written: String
    ) -> String? {
        guard !written.contains(where: { $0.isASCII && $0.isLetter }) else {
            return transcriptions.first
        }
        let name = Self(spelling: spelling)
        let readings = transcriptions.map { (sound: $0, reading: Self(sound: $0)) }
        let match =
            readings.first { $0.reading?.text == name.text }
            ?? readings.first { $0.reading?.short == name.short }
            ?? readings.first { $0.reading == nil }
        return match?.sound
    }

    /// The letters with a y only where it makes another syllable, and one letter for ん.
    ///
    /// - Parameter text: The letters.
    /// - Returns: The letters: "ki" for "kyi", "sinbun" for "simbun".
    private static func plain(_ text: String) -> String {
        text.replacing(/([bdghkmnprstwz])y(?![auo])/) { String($0.output.1) }
            .replacing(/m(?=[bpm])/, with: "n")
    }
}
