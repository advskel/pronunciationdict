/// One symbol of a General IPA reading after the table's single-symbol rows are applied, before
/// letters are joined into phonemes (REQ-CONV-1).
internal enum GeneralIPAUnit: Sendable, Hashable {
    /// A syllable boundary: the dot.
    case boundary

    /// A letter, or a phoneme the table already wrote out (ʧ as tʃ).
    case letter(String)

    /// A space between words.
    case space

    /// A stress mark.
    case stress(Stress)

    /// A syllabic ɹ, which is ɝ when stressed and ɚ otherwise.
    case syllabicRhotic
}
