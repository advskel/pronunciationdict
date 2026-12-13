/// The characters an original-language pronunciation may contain (REQ-IPA-9, D-82).
///
/// They are the IPA chart's letters and diacritics, its marks for stress, length, and tone, the
/// syllable dot, and the linking mark. The pipeline counts what is rejected, so this list grows
/// from evidence.
internal enum OriginalIPACharacters {
    /// The chart's letters outside the IPA Extensions block, the lower-case Latin letters
    /// included.
    private static let letters: Set<Unicode.Scalar> = Set(
        "abcdefghijklmnopqrstuvwxyzæçðøħŋœǀǁǂǃβθχⱱ".unicodeScalars)

    /// The IPA Extensions block, all of it letters of the chart or older IPA (U+0250 to
    /// U+02AF).
    private static let extensions: ClosedRange<Unicode.Scalar> = "\u{0250}"..."\u{02AF}"

    /// The chart's spacing marks: superscript letters, stress, length, rhoticity, the tone
    /// letters, downstep and upstep, global rise and fall, the syllable dot, the breaks, and the
    /// linking mark.
    private static let marks: Set<Unicode.Scalar> = Set(
        "ʰʱʲʷˠˤⁿˡʼˈˌːˑ˞˥˦˧˨˩ꜛꜜ↗↘.|‖‿".unicodeScalars)

    /// The chart's combining diacritics, including tone marks and the tie bars.
    private static let diacritics: Set<Unicode.Scalar> = [
        "\u{0325}", "\u{030A}", "\u{032C}", "\u{0339}", "\u{031C}", "\u{031F}", "\u{0320}",
        "\u{0308}", "\u{033D}", "\u{0329}", "\u{030D}", "\u{032F}", "\u{0311}", "\u{0324}",
        "\u{0330}", "\u{033C}", "\u{0334}", "\u{031D}", "\u{031E}", "\u{0318}", "\u{0319}",
        "\u{032A}", "\u{033A}", "\u{033B}", "\u{0303}", "\u{031A}", "\u{030B}", "\u{0301}",
        "\u{0304}", "\u{0300}", "\u{030F}", "\u{030C}", "\u{0302}", "\u{0306}", "\u{0361}",
        "\u{035C}",
    ]

    /// Whether a scalar of the decomposed string is allowed.
    ///
    /// - Parameter scalar: A scalar in Unicode NFD, so that a letter and its marks are seen
    ///   apart.
    /// - Returns: True for a letter, mark, or diacritic of the chart.
    internal static func allows(_ scalar: Unicode.Scalar) -> Bool {
        letters.contains(scalar) || extensions.contains(scalar) || marks.contains(scalar)
            || diacritics.contains(scalar)
    }

    /// Whether a scalar is one of the chart's letters, as opposed to a mark.
    ///
    /// - Parameter scalar: A scalar in Unicode NFD.
    /// - Returns: True for a letter.
    internal static func isLetter(_ scalar: Unicode.Scalar) -> Bool {
        letters.contains(scalar) || extensions.contains(scalar)
    }
}
