/// Writes a Japanese name in Latin letters as passports do: *ヤムカイ* and *やむかい* as *Yamukai*
/// (D-496).
///
/// The spelling is Hepburn's, with a long vowel written once, as in *Sato* and *Yuki*.
internal enum KanaReading {
    /// Each sign of the kana, in the order of `spellings`.
    private static let signs = Array(
        "アイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワヰヱヲ"
            + "ガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポヴ")

    /// How each sign is written.
    private static let spellings = """
        a i u e o ka ki ku ke ko sa shi su se so ta chi tsu te to na ni nu ne no ha hi fu he ho \
        ma mi mu me mo ya yu yo ra ri ru re ro wa i e o ga gi gu ge go za ji zu ze zo da ji zu \
        de do ba bi bu be bo pa pi pu pe po vu
        """
        .split(separator: " ").map(String.init)

    /// The signs with their spellings.
    private static let table = Dictionary(uniqueKeysWithValues: zip(signs, spellings))

    /// The small signs that change the vowel of the sign before.
    private static let small: [Character: String] = ["ャ": "a", "ュ": "u", "ョ": "o"]

    /// The consonants after which a small sign adds no y.
    private static let withoutGlide = ["sh", "ch", "j"]

    /// The first of the signs of hiragana.
    private static let hiragana: ClosedRange<Unicode.Scalar> = "ぁ"..."ゖ"

    /// How far a sign of katakana is from the same one of hiragana.
    private static let shift: UInt32 = 96

    /// Writes a reading in Latin letters.
    ///
    /// - Parameter kana: The reading in hiragana or katakana.
    /// - Returns: The letters, small, or nil when it holds another sign.
    internal static func letters(of kana: String) -> String? {
        var pieces: [String] = []
        var isDoubled = false
        for sign in katakana(kana) {
            if sign == "ッ" {
                isDoubled = true
            } else if sign == "ン" {
                pieces.append("n")
            } else if let vowel = small[sign] {
                guard let last = pieces.popLast(), last.count > 1 else {
                    return nil
                }
                let start = String(last.dropLast())
                pieces.append(
                    start + (withoutGlide.contains(where: start.hasSuffix) ? "" : "y") + vowel)
            } else if let spelling = table[sign] {
                // The first letter of a doubled consonant is written twice, but tch for chch.
                let double = spelling.hasPrefix("ch") ? "t" : String(spelling.prefix(1))
                pieces.append((isDoubled ? double : "") + spelling)
                isDoubled = false
            } else if sign != "ー" {
                return nil
            }
        }
        return pieces.joined()
            .replacing("ou", with: "o")
            .replacing("oo", with: "o")
            .replacing("uu", with: "u")
    }

    /// Turns hiragana into katakana.
    ///
    /// - Parameter kana: The reading.
    /// - Returns: The same in katakana.
    private static func katakana(_ kana: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in kana.unicodeScalars {
            let isHiragana = hiragana.contains(scalar)
            result.append(
                isHiragana ? Unicode.Scalar(scalar.value + shift) ?? scalar : scalar)
        }
        return String(result)
    }
}
