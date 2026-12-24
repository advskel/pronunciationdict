// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// The letters of an initialism, each written as a word (REQ-IPA-11, D-459).
extension AmericanIPA {  // swiftlint:disable:this extension_access_modifier
    /// This pronunciation of a spelling with a space between the names of the letters, where the
    /// spelling, or a word of it, is said by them: *DNA* ˌdiˌɛˈneɪ gives ˌdi ˌɛn ˈeɪ, and *SD
    /// card* ˌɛsˈdi ˌkɑɹd gives ˌɛs ˈdi ˌkɑɹd.
    ///
    /// REQ-SYL-3 would otherwise cut a letter's name in two, as it opens a syllable with the
    /// longest run of consonants that may: the respelling of *DNA* would be dee-eh-NAY.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - form: The form this pronunciation was made in.
    /// - Returns: The pronunciation; this one when no word is said so, or when the spelling's words
    ///   are not those of the pronunciation.
    public func withLettersApart(
        in spelling: String, form: IPAForm = .generalAmerican
    ) -> AmericanIPA {
        let spelled = spelling.split(whereSeparator: \.isWhitespace).map(String.init)
        // The letters of a spelling of one word may stand apart already: *NHL* ˌɛn ˌeɪtʃ ˈɛl.
        let said = spelled.count == 1 ? [Array(words.joined())] : words
        guard spelled.count == said.count else {
            return self
        }
        var tokens: [[IPAToken]] = []
        var isChanged = false
        for (word, syllables) in zip(spelled, said) {
            let named = [false, true].lazy
                .compactMap { LetterNames(word, isPlural: $0)?.tokens(of: syllables) }
                .first { !$0.isEmpty }
            isChanged = isChanged || named != nil
            tokens += named ?? [Self.tokens(of: syllables)]
        }
        return isChanged ? (try? AmericanIPA(tokens: tokens, form: form)) ?? self : self
    }

    /// A spelling as an initialism is written, when this pronunciation says it by the names of its
    /// letters (D-455): *dea* ˌdiˌiˈeɪ gives *DEA*, and *ipos* ˌaɪˌpiˈoʊz gives *IPOs*.
    ///
    /// - Parameter spelling: The spelling, in any capitals.
    /// - Returns: The spelling in capitals, but for a plural's s; nil when it has several words or
    ///   is not said so.
    public func initialism(of spelling: String) -> String? {
        guard !spelling.contains(where: \.isWhitespace) else {
            return nil
        }
        let syllables = Array(words.joined())
        let isSaid = { (isPlural: Bool) in
            LetterNames(spelling, isPlural: isPlural)?.tokens(of: syllables).isEmpty == false
        }
        guard !isSaid(false) else {
            return spelling.uppercased()
        }
        return isSaid(true) ? spelling.dropLast().uppercased() + spelling.suffix(1) : nil
    }
}
