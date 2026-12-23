/// The comparison with the owner's private reference dictionaries (`08` §3, REQ-EVAL-7, D-434,
/// D-445, D-446).
///
/// Nothing here belongs to one of them: their file names, symbols, and shorthand are in the
/// table kept beside each, outside the repository (`09` §2).
extension PipelineConstants {
    /// The ending of a reference's table file.
    internal static let referenceTableSuffix = ".table.tsv"

    /// The file of the words both references say otherwise than any sound we show, in the
    /// private folder.
    internal static let bothDifferFile = "both-differ.tsv"

    /// The file of the headwords the dictionary lacks, in the private folder, which `gaps` reads
    /// (REQ-GEN-1, D-446).
    internal static let headwordsFile = "headwords.tsv"

    /// The headwords left out of `headwordsFile` only because the lookup corrects them to another
    /// word, in the same form, for the owner to see.
    internal static let correctedHeadwordsFile = "headwords-corrected.tsv"

    /// The report's file name in a date's folder of `data/eval/results/`.
    internal static let referenceReportFile = "reference.md"

    /// The mode of a file written into the private folder: only its owner reads it.
    internal static let privateFileMode = 0o600

    /// What starts a comment line in a reference and in its table.
    internal static let referenceCommentMark = "#"

    /// The most optional parts a form may have and still be read; each doubles its readings.
    internal static let mostOptionalReferenceParts = 5

    /// REQ-EVAL-7: the sounds read alike on both sides, applied in this order: ə and ʌ, with ɚ
    /// and ɝ, which are the same pair before an ɹ, and -ʃənəl and -ʃnəl.
    internal static let soundsReadAlike = [("ʌ", "ə"), ("ɝ", "ɚ"), ("ʃənəl", "ʃnəl")]

    /// The consonants after which an l, n, or m is no syllable of its own (*curl*, *kiln*).
    internal static let neverBeforeSyllabic: Set<String> = ["ɹ", "l", "w", "j"]

    /// REQ-EVAL-7: the popularity from which a word counts as popular, P-REV-8's.
    internal static let comparedPopularity = 75

    /// P-SRCH-5: the lowest popularity of a key that a word is corrected to (D-245).
    internal static let correctedPopularity = 64

    /// How many rows one task compares.
    internal static let comparedTogether = 256

    /// How many headwords one task asks the lookup about, enough to be worth a
    /// `CorrectionScreen` of its own.
    internal static let headwordsTogether = 2_048

    /// Wiktionary's parts of speech that are no word to look up, besides the affixes of D-142.
    internal static let headwordlessParts: Set<String> = ["character", "symbol"]

    /// Wiktionary's tags of a sense that gives only a form, another spelling, an abbreviation, or
    /// a misspelling of another word (REQ-GEN-1).
    internal static let formOnlyTags: Set<String> = ["form-of", "alt-of", "misspelling"]
}
