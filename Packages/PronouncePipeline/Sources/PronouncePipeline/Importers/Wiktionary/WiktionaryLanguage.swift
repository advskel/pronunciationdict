/// Turns a language code of Wiktionary's into the BCP 47 code an original is stored under
/// (REQ-ENT-3, D-219).
internal enum WiktionaryLanguage {
    /// What separates the subtags of a code.
    private static let separator: Character = "-"

    /// The lengths of a language subtag.
    private static let languageLengths = 2...3

    /// The length of a script subtag, such as `Hant`.
    private static let scriptLength = 4

    /// The length of a region subtag of letters, such as `BR`.
    private static let regionLetters = 2

    /// The length of a region subtag of digits, such as `419`.
    private static let regionDigits = 3

    /// The end of Wiktionary's codes for the reconstructed languages, as in `gem-pro`.
    private static let reconstructed = "-pro"

    /// Whether a language is one that people grow up with, whose names can be native forms and be
    /// asked about (D-475, REQ-GEN-1).
    ///
    /// - Parameter code: The code of Wiktionary's.
    /// - Returns: False for a dead, made-up, or reconstructed language, such as `la` and `gem-pro`;
    ///   true for `oc-pro`, the Provençal of today, whose first subtag is no family but a language.
    internal static func isLiving(_ code: String) -> Bool {
        let isFamily = code.prefix { $0 != separator }.count == languageLengths.upperBound
        return !WiktionaryTags.notLiving.contains(code)
            && !(isFamily && code.hasSuffix(reconstructed))
    }

    /// The codes a source word is looked up under: the code as written, its entry in P-SRC-1's
    /// table, then the same for its part before the first hyphen (D-148, D-219).
    ///
    /// - Parameter code: The code as the link writes it, such as `cmn` or `la-new`.
    /// - Returns: The codes, without repeats, in that order.
    internal static func lookups(of code: String) -> [String] {
        var codes = [code]
        if let mapped = PipelineConstants.wiktionaryLanguageCodes[code] {
            codes.append(mapped)
        }
        if let hyphen = code.firstIndex(of: separator) {
            let main = String(code[..<hyphen])
            codes.append(main)
            if let mapped = PipelineConstants.wiktionaryLanguageCodes[main] {
                codes.append(mapped)
            }
        }
        var seen: Set<String> = []
        return codes.filter { seen.insert($0).inserted }
    }

    /// The BCP 47 code for a code of Wiktionary's entries (D-219).
    ///
    /// A code in P-SRC-1's table becomes its BCP 47 code. Any other code must be BCP 47 as it
    /// stands: a language subtag of two or three letters, then at most a script and a region.
    /// Wiktionary's own codes, such as `zlw-opl` (Old Polish), are refused.
    ///
    /// - Parameter code: The code.
    /// - Returns: The BCP 47 code, or nil when the code is not one.
    internal static func standard(_ code: String) -> String? {
        if let mapped = PipelineConstants.wiktionaryLanguageCodes[code] {
            return mapped
        }
        let subtags = code.split(separator: separator, omittingEmptySubsequences: false)
        guard let language = subtags.first, languageLengths.contains(language.count),
            language.allSatisfy(isLetter)
        else {
            return nil
        }
        var rest = subtags.dropFirst()
        if let script = rest.first, script.count == scriptLength, script.allSatisfy(isLetter) {
            rest = rest.dropFirst()
        }
        if let region = rest.first, isRegion(region) {
            rest = rest.dropFirst()
        }
        return rest.isEmpty ? code : nil
    }

    /// Whether a character is an ASCII letter.
    ///
    /// - Parameter character: The character.
    /// - Returns: True for a to z in either case.
    private static func isLetter(_ character: Character) -> Bool {
        character.isASCII && character.isLetter
    }

    /// Whether a subtag is a region: two letters or three digits.
    ///
    /// - Parameter subtag: The subtag.
    /// - Returns: True for a region.
    private static func isRegion(_ subtag: Substring) -> Bool {
        (subtag.count == regionLetters && subtag.allSatisfy(isLetter))
            || (subtag.count == regionDigits && subtag.allSatisfy { $0.isASCII && $0.isNumber })
    }
}
