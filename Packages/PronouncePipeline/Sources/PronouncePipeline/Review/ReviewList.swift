import Foundation

/// A list of the AI review (REQ-REV-1, REQ-REV-5 to -10, REQ-REV-15, REQ-REV-16).
internal enum ReviewList: String, Sendable, CaseIterable {
    /// The descriptions the AI wrote, each asked whether the evidence confirms it (REQ-REV-9).
    case contexts = "contexts"

    /// The changes one reviewer proposed, each asked of a second one (REQ-REV-10).
    case looks = "looks"

    /// The native spellings of names that only Wikidata gives (REQ-REV-16).
    case natives = "natives"

    /// Spellings with several meanings or sounds, each asked what comes first (REQ-REV-5).
    case order = "order"

    /// The other spellings, each asked how it is said (REQ-REV-7).
    case say = "say"

    /// The descriptions no evidence settled, each looked up on the web (REQ-REV-9).
    case search = "search"

    /// The doubtful pronunciations, each asked of a second reviewer beside the others (REQ-REV-15).
    case sounds = "sounds"

    /// Words, each asked which of its sounds go with which use.
    case wordSenses = "senses"

    /// The file of the lines to ask, from the repository's folder.
    internal var questionsPath: String {
        switch self {
        case .wordSenses:
            PipelineConstants.sensesPath

        case .contexts, .looks, .natives, .order, .say, .search, .sounds:
            "\(PipelineConstants.reviewQuestionsPrefix)\(rawValue)."
                + PipelineConstants.recordsExtension
        }
    }

    /// The file of the lines whose answer is certain, from the repository's folder.
    internal var controlsPath: String {
        switch self {
        case .wordSenses:
            PipelineConstants.senseControlsPath

        case .contexts, .looks, .natives, .order, .say, .search, .sounds:
            "\(PipelineConstants.reviewQuestionsPrefix)\(rawValue)-controls."
                + PipelineConstants.recordsExtension
        }
    }

    /// The file of the list's instructions, in the review's folder.
    internal var instructions: String {
        switch self {
        case .wordSenses:
            PipelineConstants.generatorInstructions

        case .contexts, .looks, .natives, .order, .say, .search, .sounds:
            "INSTRUCTIONS-\(rawValue).md"
        }
    }

    /// How many lines a chunk asks, without its hidden ones (P-REV-2, P-REV-10).
    internal var chunkLines: Int {
        switch self {
        case .contexts, .looks, .natives, .order, .sounds, .wordSenses:
            PipelineConstants.reviewChunkLines

        case .say:
            PipelineConstants.reviewSayLines

        case .search:
            PipelineConstants.reviewSearchLines
        }
    }

    /// How many hidden lines a chunk holds (P-REV-3, P-REV-10).
    internal var hiddenLines: Int {
        switch self {
        case .contexts, .looks, .natives, .order, .sounds, .wordSenses:
            PipelineConstants.reviewHiddenLines

        case .say:
            PipelineConstants.reviewSayHiddenLines

        case .search:
            0
        }
    }

    /// Whether the lines to ask are shuffled before they are cut into chunks; the others are asked
    /// in their file's order, the most useful first.
    internal var isShuffled: Bool { self == .wordSenses }

    /// Whether an accepted chunk also saves the fingerprints of its lines, since most of its
    /// answers leave nothing else (REQ-REV-14).
    internal var savesFingerprints: Bool { self == .say }

    /// The fingerprints of the lines that accepted chunks of the list cover, so that a new chunk
    /// asks none of them again before the next build.
    ///
    /// - Parameter folder: The folder of accepted answers.
    /// - Returns: The fingerprints; none for a list whose lines have none.
    /// - Throws: `PipelineError` for a file that cannot be read.
    internal func answeredFingerprints(in folder: URL) throws(PipelineError) -> Set<String> {
        let path = PipelineConstants.reviewFolder
        return switch self {
        case .contexts, .search, .wordSenses:
            []

        case .looks:
            try LookAnswers.read(folder: folder, path: path).identities

        case .natives:
            try NativeAnswers.read(folder: folder, path: path).fingerprints

        case .order, .say:
            try SpellingAnswers.read(folder: folder, path: path).fingerprints

        case .sounds:
            try SoundAnswers.read(folder: folder, path: path).identities
        }
    }
}
