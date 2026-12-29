/// Writes a Japanese name in Latin letters as passports do: *ヤムカイ* and *やむかい* as *Yamukai*
/// (D-496).
///
/// The spelling is Hepburn's, with a long vowel written once, as in *Sato* and *Yuki*, but not
/// where the second part of a name begins with *u*, as in *Sonouchi* (R8-29).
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

    /// The characters that begin with *u* a part of a name after its first, with the readings that
    /// they begin with, in hiragana (R8-29).
    ///
    /// A *u* that opens one of them is no long vowel.
    private static let opening: [Character: [String]] = [
        "上": ["うえ", "うわ"], "内": ["うち"], "浦": ["うら"], "裏": ["うら"], "海": ["うみ"],
        "梅": ["うめ"], "馬": ["うま"], "牛": ["うし"], "宇": ["う"], "臼": ["うす"], "氏": ["うじ"],
        "植": ["うえ"], "瓜": ["うり"], "歌": ["うた"], "魚": ["うお"], "打": ["うち"],
        "請": ["うけ"], "受": ["うけ"],
    ]

    /// What stands for a *u* that stays, while the long vowels are made short.
    private static let kept = "U"

    /// The first of the signs of hiragana.
    private static let hiragana: ClosedRange<Unicode.Scalar> = "ぁ"..."ゖ"

    /// How far a sign of katakana is from the same one of hiragana.
    private static let shift: UInt32 = 96

    /// Writes a reading in Latin letters.
    ///
    /// - Parameters:
    ///   - kana: The reading in hiragana or katakana.
    ///   - written: The name's characters, whose second and later ones may begin with *u*.
    /// - Returns: The letters, small, or nil when it holds another sign.
    internal static func letters(of kana: String, written: String) -> String? {
        let sounds = Array(katakana(kana))
        var pieces: [String] = []
        var isDoubled = false
        for (place, sign) in sounds.enumerated() {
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
                let isKept = sign == "ウ" && opens(sounds, at: place, of: written)
                pieces.append((isDoubled ? double : "") + (isKept ? kept : spelling))
                isDoubled = false
            } else if sign != "ー" {
                return nil
            }
        }
        return pieces.joined()
            .replacing("ou", with: "o")
            .replacing("oo", with: "o")
            .replacing("uu", with: "u")
            .replacing(kept, with: "u")
    }

    /// Whether a *u* of a reading begins the reading of a character of the name after its first.
    ///
    /// - Parameters:
    ///   - signs: The reading in katakana.
    ///   - place: The place of the *u* in it.
    ///   - written: The name's characters.
    /// - Returns: True when a character that opens with *u* can have the reading from there.
    private static func opens(_ signs: [Character], at place: Int, of written: String) -> Bool {
        let characters = Array(written)
        return characters.indices.dropFirst().contains { index in
            // Each character before has a sign of its own, and each after has one too.
            place >= index && signs.count - place >= characters.count - index
                && (opening[characters[index]] ?? []).contains { reading in
                    signs[place...].starts(with: katakana(reading))
                }
        }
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
