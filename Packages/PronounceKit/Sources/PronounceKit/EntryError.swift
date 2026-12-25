/// Why an entry or a pronunciation breaks a rule of `04` §1 (REQ-ENT).
public enum EntryError: Error, Sendable, Hashable {
    /// A confidence outside 0 to 1 (P-CONF); it carries the value.
    case confidenceOutOfRange(Double)

    /// A `word` or `name` entry with a context: its context is empty (REQ-ENT-2).
    case contextNotAllowed

    /// A `place`, `person`, `organization`, or `topic` record with no context (`04` §2).
    case contextRequired

    /// Text that holds a line break or another control character (REQ-REC-3, R1-20); it carries
    /// the field.
    case controlCharacter(String)

    /// The same pronunciation twice in one entry: the same IPA and language (REQ-REC-3, R1-20);
    /// it carries the IPA.
    case duplicatePronunciation(String)

    /// A spelling whose search key is empty (REQ-KEY-2, REQ-REC-3, R1-20).
    case emptySearchKey

    /// Empty text (REQ-REC-3, R1-20); it carries the field.
    case emptyText(String)

    /// An `en-US` pronunciation that cannot be normalized (REQ-ENT-4).
    case invalidAmericanIPA(IPAError)

    /// A native form that breaks REQ-ENT-10: a spelling on an `en-US` pronunciation or longer than
    /// P-ENT-10, a traditional form that is not of Chinese or does not differ, or, on an entry
    /// other than a `name`, a language alone; it carries the field.
    case invalidNativeForm(String)

    /// An original-language pronunciation that breaks REQ-IPA-9 (REQ-ENT-4).
    case invalidOriginalIPA(OriginalIPAError)

    /// A reference that is empty, padded with a space, holds a control character, is given
    /// twice, or names a source the pronunciation does not have (REQ-DB-10, R1-20).
    case invalidReference(SourceReference)

    /// A sense on an entry other than a `word` without a context, or one that repeats a tag, is
    /// too long, or holds a usage (REQ-ENT-1, D-430).
    case invalidSense

    /// `original` on an `en-US` pronunciation, or another label on another language (REQ-ENT-7).
    case labelContradictsLanguage

    /// An entry with no pronunciation (REQ-ENT-3).
    case noPronunciations

    /// A pronunciation with no source (REQ-ENT-3).
    case noSources

    /// A language other than `en-US` whose language is English, `und`, `mul`, or `zxx`, which
    /// is no original language (REQ-REC-3, D-151); it carries the code.
    case notOriginalLanguage(String)

    /// A pronunciation that reads but is not in its stored form; it carries the stored form, so
    /// that a hand-written line is easy to fix. It is rejected, never repaired (REQ-REC-1).
    case notStoredForm(String)

    /// Text with a space at either end (REQ-REC-3, R1-20); it carries the field.
    case paddedText(String)

    /// A source given twice on one pronunciation (REQ-ENT-3, R1-20); it carries the source.
    case repeatedSource(SourceCode)
}
