/// What a pronunciation is (REQ-ENT-3, P-ENT-2).
public enum PronunciationLabel: Sendable, Hashable, CaseIterable {
    /// An AI answer generated in bulk; its code is `ai`.
    case aiAnswer

    /// Another American pronunciation of an ordinary entry.
    case also

    /// The American pronunciation of an entry that also has an original one (REQ-ENT-7).
    case american

    /// The first American pronunciation of an ordinary entry.
    case common

    /// Built by rule from known words.
    case derived

    /// Built by rule from a main sound of a word that has several (REQ-WF-11, D-541).
    case derivedMain

    /// A guess from a model on the phone.
    case guess

    /// How the place is said locally.
    case local

    /// The pronunciation in the original language (REQ-ENT-7).
    case original

    /// How the person says their own name; its code is `self`.
    case own

    /// The labels a record may carry; the merge assigns every other one (`04` §2).
    public static let recordLabels: Set<Self> = [.local, .own, .original]

    /// The code written in records and in the dictionary (P-ENT-2).
    public var code: String { KitConstants.labelCodes[self] ?? "" }

    /// Whether the lookup built the pronunciation from known words.
    public var isDerived: Bool { self == .derived || self == .derivedMain }

    /// Whether it is one of the main sounds of an entry that has several (REQ-UI-34, D-541).
    public var isMain: Bool { self == .common || self == .derivedMain }

    /// Whether a pronunciation with this label keeps the vowel its source gives before ɹ
    /// (REQ-IPA-10).
    public var keepsVowelsBeforeR: Bool { self == .local || self == .own }

    /// Finds the label a code names.
    ///
    /// - Parameter code: A code of P-ENT-2.
    public init?(code: String) {
        guard let label = Self.allCases.first(where: { $0.code == code }) else {
            return nil
        }
        self = label
    }
}
