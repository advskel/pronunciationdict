/// Where a pronunciation came from: a dictionary source of P-SRC, or a model engine.
///
/// The set is open, because a guess's sources are the engines that gave it (REQ-FB-6).
public struct SourceCode: Sendable, Hashable, RawRepresentable, CustomStringConvertible {
    /// The override list (P-SRC), whose pronunciations keep the vowel before ɹ (REQ-IPA-10).
    public static let override = Self(rawValue: KitConstants.overrideSource)

    /// Wikipedia (P-SRC), whose references are articles' titles (REQ-DB-10).
    public static let wikipedia = Self(rawValue: KitConstants.wikipediaSource)

    /// The AI answers made in bulk (P-SRC), whose entries step 3 and `gaps` may pass over
    /// (D-351, D-353).
    public static let generated = Self(rawValue: KitConstants.generatedSource)

    /// The table of pinyin syllables, "Pinyin rules" (REQ-CONV-7, D-485).
    public static let pinyin = Self(rawValue: KitConstants.pinyinSource)

    /// The code.
    public let rawValue: String

    /// The code.
    public var description: String { rawValue }

    /// Wraps a code.
    ///
    /// - Parameter rawValue: The code.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}
