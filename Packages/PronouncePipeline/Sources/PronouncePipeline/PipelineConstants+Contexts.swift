import PronounceKit

/// The values of the check of the descriptions the AI wrote (`05` §4.2, REQ-REV-8 to -12, D-444).
extension PipelineConstants {
    /// REQ-REV-8: the manifest code of the snapshot of what Wikipedia says about the described
    /// entries; it is read only by `review-evidence` and has no `source` row.
    internal static let wikipediaEvidence = SourceCode(rawValue: "wikipedia_evidence")

    /// REQ-REV-8: what `fetch` is asked for to make that snapshot.
    internal static let evidenceArgument = "evidence"

    /// REQ-REV-8: the start of the snapshot's name, which its date and extension follow.
    internal static let evidenceSnapshotPrefix = "wikipedia-evidence-"

    /// P-REV-9: the titles of one request for evidence.
    internal static let evidenceTitles = 50

    /// REQ-REV-8: the seconds between two requests for evidence, so that the server is asked
    /// gently even when it does not say that it is busy.
    internal static let evidenceSpacing = 3

    /// REQ-REV-8: how often one request for evidence is made: a server that refuses twice is left
    /// alone, and the crawl stops.
    internal static let evidenceAttempts = 2

    /// REQ-REV-11: the entries of each kind that Wikipedia itself describes whose articles are
    /// asked for too, for the hidden lines whose answer is `yes`.
    internal static let evidenceControlTitles = 70

    /// REQ-REV-8: the joined evidence of each described entry, not in git.
    internal static let evidencePath = "data/work/review/evidence.jsonl"

    /// REQ-REV-13: Wiktionary's definitions of the words split by their senses, not in git.
    internal static let definitionsPath = "data/work/review/definitions.jsonl"

    /// REQ-REV-9: the characters of evidence in one line, about.
    internal static let evidenceLineLength = 600

    /// REQ-REV-9: the characters of an article's start in a line.
    internal static let evidenceArticleLength = 200

    /// REQ-REV-9: the characters of any other piece of evidence.
    internal static let evidencePieceLength = 120

    /// REQ-REV-9: the lines of a page of several meanings that are given: those that share the
    /// most words with the description, and then the page's first others.
    internal static let evidenceNearMeanings = 3

    /// REQ-REV-9: the page's first other lines.
    internal static let evidenceOtherMeanings = 2

    /// REQ-REV-8: the characters of evidence in a line of the second round, about (D-449).
    internal static let closerLineLength = 1_800

    /// REQ-REV-8: the characters of an article's start in the second round.
    internal static let closerStartLength = 450

    /// REQ-REV-8: the characters of a passage further on in an article.
    internal static let closerPassageLength = 250

    /// REQ-REV-8: the passages of one article, at most.
    internal static let closerPassages = 2

    /// REQ-REV-8: what the second round's snapshot has after its date.
    internal static let closerSnapshotMark = "-closer"

    /// REQ-REV-9: the definitions of Wiktionary in a line, at most.
    internal static let evidenceGlosses = 5

    /// REQ-REV-13: the definitions given for each part of speech of a split word, at most: enough
    /// for *address*, whose sixth as a noun is where someone lives.
    internal static let definitionsOfPart = 6

    /// REQ-REV-8: the definitions followed from a word that is only a form of another, at most.
    internal static let definitionsFollowed = 3

    /// REQ-REV-13: the characters of a definition.
    internal static let definitionLength = 100

    /// REQ-REV-8: the fewest letters of a word by which a description and evidence are compared.
    internal static let shortestContentWord = 4

    /// REQ-REV-8: the letters by which two words count as the same, so that *Austria* meets
    /// *Austrian*.
    internal static let contentWordLetters = 5

    /// REQ-REV-11: the hidden lines of each sort that `review-evidence` makes, at most.
    internal static let contextControls = 300

    /// REQ-REV-9: the start of the link to an article of Wikipedia, whose title follows.
    internal static let wikipediaLink = "https://en.wikipedia.org/wiki/"

    /// REQ-REV-9: the start of the link to an entry of Wiktionary, whose headword follows.
    internal static let wiktionaryLink = "https://en.wiktionary.org/wiki/"
}
