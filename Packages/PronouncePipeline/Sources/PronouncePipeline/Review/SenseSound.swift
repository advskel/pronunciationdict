import PronounceKit

/// One sound of a word as an accepted answer keeps it, by its IPA and language (REQ-REV-3).
internal struct SenseSound: Codable, Hashable, Sendable {
    /// The IPA.
    internal let ipa: String

    /// The language of an original-language sound; nil for American English.
    internal let lang: String?

    /// Whether a pronunciation of an entry has the sound (REQ-MRG-2), or is the same original one.
    ///
    /// - Parameter merged: The pronunciation.
    /// - Returns: True when it has.
    internal func isSame(as merged: MergedPronunciation) -> Bool {
        let language = merged.stored.pronunciation.language
        guard lang == nil else {
            return language.code == lang && merged.stored.pronunciation.ipa == ipa
        }
        guard language.isAmericanEnglish, let sound = try? AmericanIPA(ipa) else {
            return false
        }
        return merged.units.contains { $0.isSame(as: sound) }
    }
}
