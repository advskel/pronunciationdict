import PronounceKit

/// The values of `docs/spec/00-parameters.md` and the fixed names of `05` that the pipeline uses,
/// each cited by its ID (REQ-ARCH-6).
internal enum PipelineConstants {
    /// P-SRC: Misaki's gold dictionary, which is case-aware.
    internal static let misakiGold = SourceCode(rawValue: "misaki_gold")

    /// P-SRC: Misaki's silver dictionary, which is not case-aware.
    internal static let misakiSilver = SourceCode(rawValue: "misaki_silver")

    /// P-SRC: AmEPD, which is not case-aware.
    internal static let amepd = SourceCode(rawValue: "amepd")

    /// P-SRC: CMUdict, which is not case-aware.
    internal static let cmudict = SourceCode(rawValue: "cmudict")

    /// The 2020 Census's last names (`05` §2, D-96).
    ///
    /// A manifest code, not a P-SRC code: the list carries no pronunciations and has no rank.
    internal static let censusLastNames = SourceCode(rawValue: "census_last_names")

    /// The 2020 Census's first names (`05` §2, D-96).
    ///
    /// A manifest code, not a P-SRC code.
    internal static let censusFirstNames = SourceCode(rawValue: "census_first_names")

    /// The source manifest, from the repository's root (REQ-SRC-1).
    internal static let manifestPath = "data/sources.json"

    /// The downloads, one folder for each source (`02` §3, REQ-IMP-3).
    internal static let rawFolder = "data/raw"

    /// The importers' output (`02` §3, `05` §1).
    internal static let workFolder = "data/work"

    /// The extension of a file of records (`04` §2).
    internal static let recordsExtension = "jsonl"

    /// The ending of a log of rejected rows (REQ-IMP-2).
    internal static let rejectsSuffix = ".rejects.tsv"

    /// The ending of the list of A-6's check (D-88).
    internal static let flapCheckSuffix = ".flaps.tsv"

    /// The User-Agent of every request (REQ-SRC-4).
    ///
    /// It names the tool and gives no name or email, as D-67's did.
    internal static let userAgent = "pronounce-pipeline (pronunciation-dict data pipeline)"
}
