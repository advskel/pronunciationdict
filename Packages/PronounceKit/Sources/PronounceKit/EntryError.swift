/// Why an entry or a pronunciation breaks a rule of `04` §1 (REQ-ENT).
public enum EntryError: Error, Sendable, Hashable {
    /// A confidence outside 0 to 1 (P-CONF); it carries the value.
    case confidenceOutOfRange(Double)

    /// A `word` or `name` entry with a context: its context is empty (REQ-ENT-2).
    case contextNotAllowed

    /// A `place`, `person`, `organization`, or `topic` entry with no context (REQ-ENT-2).
    case contextRequired

    /// An `en-US` pronunciation that cannot be normalized (REQ-ENT-4).
    case invalidAmericanIPA(IPAError)

    /// An original-language pronunciation that breaks REQ-IPA-9 (REQ-ENT-4).
    case invalidOriginalIPA(OriginalIPAError)

    /// A reference that is empty, given twice, or of a source the pronunciation does not have
    /// (REQ-DB-10).
    case invalidReference(SourceReference)

    /// `original` on an `en-US` pronunciation, or another label on another language (REQ-ENT-7).
    case labelContradictsLanguage

    /// An entry with no pronunciation (REQ-ENT-3).
    case noPronunciations

    /// A pronunciation with no source (REQ-ENT-3).
    case noSources

    /// A pronunciation that reads but is not in its stored form; it carries the stored form, so
    /// that a hand-written line is easy to fix. It is rejected, never repaired (REQ-REC-1).
    case notStoredForm(String)
}
