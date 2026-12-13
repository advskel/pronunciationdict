/// Which rows of table 2.1 a pronunciation is written with (A-4, REQ-IPA-10).
public enum IPAForm: Sendable, Hashable {
    /// General American: every row of table 2.1 applies (A-4).
    case generalAmerican

    /// The vowel the source gives before ɹ is kept: the rows that merge sounds do not apply. For
    /// a pronunciation labeled `local` or `self`, or given by the override list (REQ-IPA-10,
    /// D-75).
    case keepingVowelsBeforeR
}
