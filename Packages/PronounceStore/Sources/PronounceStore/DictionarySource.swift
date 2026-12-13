import PronounceKit

/// One row of the `source` table: a source with its rank, license, and credit (REQ-READ-4,
/// REQ-OUT-4).
public struct DictionarySource: Sendable, Hashable {
    /// The source's code (P-SRC).
    public let code: SourceCode

    /// The name shown.
    public let name: String

    /// The rank; 1 is highest (P-SRC).
    public let rank: Int

    /// The license.
    public let license: String

    /// Where the source is found.
    public let url: String

    /// Its version: a commit, a dump date, or a retrieval date (REQ-SRC-1).
    public let version: String

    /// The credit line shown on the data sources screen (REQ-LIC-4).
    public let credit: String

    /// Makes a source row.
    ///
    /// - Parameters:
    ///   - code: The code.
    ///   - name: The name.
    ///   - rank: The rank.
    ///   - license: The license.
    ///   - url: The address.
    ///   - version: The version.
    ///   - credit: The credit line.
    public init(
        code: SourceCode,
        name: String,
        rank: Int,
        license: String,
        url: String,
        version: String,
        credit: String
    ) {
        self.code = code
        self.name = name
        self.rank = rank
        self.license = license
        self.url = url
        self.version = version
        self.credit = credit
    }
}
