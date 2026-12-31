import PronounceKit

/// What an importer made of its source: records, rejected rows, and the count of rows read
/// (REQ-IMP-1, REQ-IMP-2).
internal struct ImportResult {
    /// How many rows the source holds: lines, entries, or keys.
    internal let rowsRead: Int

    /// The records, in order.
    internal let records: [Record]

    /// The rows rejected or skipped, with their reasons.
    internal let rejects: [RejectedRow]

    /// How many null values the source holds, which are skipped as its rules say and counted
    /// (`05` §3, REQ-IMP-2, R1-37); 0 for a source without nulls.
    internal let nullsSkipped: Int

    /// The entries A-6's check lists: a flap and no t in the spelling (D-88); empty for a
    /// source without flaps.
    internal let flapsWithoutT: [String]

    /// The spellings the source gives as a given name or a surname, which confirm its proper
    /// nouns as names in the merge (D-144); empty for every source but Wiktionary.
    internal var personalNames: Set<String> = []

    /// The merge keys of the source's small-letter headwords, which are ordinary words
    /// (REQ-CAT-3); empty for every source but Wiktionary.
    internal var ordinaryWords: Set<ExactText> = []

    /// The spellings that the source has only as a misspelling, each with the word it stands for
    /// (REQ-MRG-17); empty for every source but Wiktionary.
    internal var misspellings: [ExactText: String] = [:]

    /// What the source's pages say of its headwords' meanings (REQ-REV-1, REQ-REV-2); empty for
    /// every source but Wiktionary.
    internal var headwords = HeadwordMeanings()

    /// The records of names that hold native forms alone and join the entries there are, making
    /// none (D-475); from Wiktionary's sections of other languages and from Wikidata.
    internal var nativeNames: [Record] = []

    /// Where the names come from, as the English entries say (D-475); of no name for every source
    /// but Wiktionary.
    internal var nameOrigins = NameOrigins.unknown

    /// The names in Latin letters that `gaps` may ask about (REQ-GEN-1, D-470); empty for every
    /// source but Wiktionary.
    internal var latinNames: Set<ExactText> = []

    /// The names in Latin letters that nobody ever wrote (D-521); empty for every source but
    /// Wiktionary.
    internal var reconstructedNames: Set<ExactText> = []

    /// The infobox names of Wikipedia's articles, with their counts and kinds, for the report
    /// (D-167); empty for every source but Wikipedia.
    internal var infoboxes: [String: InfoboxTally] = [:]
}
