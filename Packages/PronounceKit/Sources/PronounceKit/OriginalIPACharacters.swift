/// The characters an original-language pronunciation may contain (REQ-IPA-9, D-82).
///
/// They are the current IPA chart's letters and diacritics, its marks for stress, length, and
/// tone, the syllable dot, and the linking mark (D-151). Letters the IPA has withdrawn, such as
/// the ligatures ʦ and ʧ, are refused, and so are the breaks | and ‖ (D-151). The pipeline
/// counts what is rejected, so this list grows from evidence. A string is checked in Unicode
/// NFD, where a letter and its marks are seen apart.
internal enum OriginalIPACharacters {
    /// The chart's letters outside the IPA Extensions block, the lower-case Latin letters
    /// included. ç is not among them: decomposed, it is c and a cedilla.
    private static let letters: Set<Unicode.Scalar> = Set(
        "abcdefghijklmnopqrstuvwxyzæðøħŋœǀǁǂǃβθχⱱ".unicodeScalars)

    /// The current chart's letters in the IPA Extensions block (U+0250 to U+02AF).
    ///
    /// They are its consonants, then its vowels, with ɚ and ɝ, the r-colored vowels American
    /// English transcriptions write (D-151). The block's withdrawn letters, such as ʦ ʧ ʨ ʣ ʤ
    /// ʥ, ɩ ɷ, the clicks ʇ ʗ ʖ, ʞ, and the Sinological ɿ ʅ ʮ ʯ, are not among them.
    private static let extensions: Set<Unicode.Scalar> = Set(
        ("ʈɖɟɡɢʔɱɳɲɴʙʀɾɽɸʃʒʂʐʝɣʁʕɦɬɮʋɹɻɰɭʎʟʘɓɗʄɠʛʍɥʜʢʡɕʑɺɧɫ" + "ɨʉɯɪʏʊɘɵɤəɛɜɞʌɔɐɶɑɒɚɝ")
            .unicodeScalars)

    /// The chart's spacing marks.
    ///
    /// They are its superscript letters, stress, length, rhoticity, the tone letters, downstep
    /// and upstep, global rise and fall, the syllable dot, and the linking mark. The breaks |
    /// and ‖ are refused (D-151). Each counts as a character of its own toward P-ENT-6: tʰ is
    /// two (D-151). ˀ, a catch in the throat, is not on the chart: Vietnamese needs it, as in
    /// *Nguyễn* ŋwiən˦ˀ˥ (D-499).
    private static let marks: Set<Unicode.Scalar> = Set(
        "ʰʱʲʷˠˤˀⁿˡʼˈˌːˑ˞˥˦˧˨˩ꜛꜜ↗↘.‿".unicodeScalars)

    /// The chart's combining diacritics, including its tone marks and the tie bars.
    private static let diacritics: Set<Unicode.Scalar> = [
        "\u{0325}", "\u{030A}", "\u{032C}", "\u{0339}", "\u{031C}", "\u{031F}", "\u{0320}",
        "\u{0308}", "\u{033D}", "\u{0329}", "\u{030D}", "\u{032F}", "\u{0311}", "\u{0324}",
        "\u{0330}", "\u{033C}", "\u{0334}", "\u{031D}", "\u{031E}", "\u{0318}", "\u{0319}",
        "\u{032A}", "\u{033A}", "\u{033B}", "\u{0303}", "\u{031A}", "\u{030B}", "\u{0301}",
        "\u{0304}", "\u{0300}", "\u{030F}", "\u{030C}", "\u{0302}", "\u{0306}", "\u{0361}",
        "\u{035C}", "\u{1DC4}", "\u{1DC5}", "\u{1DC8}",
    ]

    /// The cedilla, which is not a diacritic of the chart but is part of its letter ç.
    private static let cedilla: Unicode.Scalar = "\u{0327}"

    /// The letter that the cedilla makes ç of.
    private static let cedillaLetter: Unicode.Scalar = "c"

    /// Finds the first scalar of a word that is not allowed.
    ///
    /// A cedilla is allowed only on c, where the two are the chart's letter ç.
    ///
    /// - Parameter word: One word's scalars in Unicode NFD.
    /// - Returns: The scalar that rejects the word, or nil when every scalar is a letter, mark,
    ///   or diacritic of the chart.
    internal static func firstRefused(in word: some Sequence<Unicode.Scalar>) -> Unicode.Scalar? {
        // What a combining mark stands on: the last letter or spacing mark before it.
        var base: Unicode.Scalar?
        for scalar in word {
            if isLetter(scalar) || marks.contains(scalar) {
                base = scalar
            } else if scalar == cedilla {
                guard base == cedillaLetter else {
                    return scalar
                }
            } else if !diacritics.contains(scalar) {
                return scalar
            }
        }
        return nil
    }

    /// Whether a scalar is one of the chart's letters, as opposed to a mark.
    ///
    /// - Parameter scalar: A scalar in Unicode NFD.
    /// - Returns: True for a letter.
    internal static func isLetter(_ scalar: Unicode.Scalar) -> Bool {
        letters.contains(scalar) || extensions.contains(scalar)
    }
}
