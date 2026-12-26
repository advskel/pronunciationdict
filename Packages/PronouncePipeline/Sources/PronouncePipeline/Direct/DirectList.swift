/// A list of names that the model is asked by direct calls, each with its own model and
/// instructions (REQ-GEN-12, P-GEN-13, D-501, D-502).
internal enum DirectList: String, CaseIterable, Sendable {
    /// The names of well-known people, whole (D-495).
    case knownPeople = "known-people"

    /// The given names and surnames the dictionary lacks (D-494).
    case missingNames = "missing-names"

    /// The model's full ID, which `claude` takes (D-501).
    internal var model: String {
        switch self {
        case .knownPeople:
            PipelineConstants.directPeopleModel

        case .missingNames:
            PipelineConstants.directNamesModel
        }
    }

    /// The effort of its calls.
    internal var effort: String {
        switch self {
        case .knownPeople:
            PipelineConstants.directPeopleEffort

        case .missingNames:
            PipelineConstants.directNamesEffort
        }
    }

    /// How many of its lines one call asks, the hidden ones not counted.
    internal var linesPerCall: Int {
        switch self {
        case .knownPeople:
            PipelineConstants.directPeoplePerCall

        case .missingNames:
            PipelineConstants.directNamesPerCall
        }
    }

    /// How many of a call's hidden names must be close.
    internal var fewestClose: Int {
        switch self {
        case .knownPeople:
            PipelineConstants.directPeopleFewestClose

        case .missingNames:
            PipelineConstants.directNamesFewestClose
        }
    }

    /// The file of its instructions, in `data/direct/`.
    internal var instructionsFile: String { "INSTRUCTIONS-\(rawValue).md" }

    /// The file of its hidden names, in `data/direct/`.
    internal var hiddenFile: String { "\(rawValue)-hidden.tsv" }
}
