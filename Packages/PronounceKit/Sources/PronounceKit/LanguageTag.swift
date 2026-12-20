/// A language code: a well-formed BCP 47 tag in its canonical case (REQ-ENT-3, REQ-REC-3, D-87).
///
/// The grammar is RFC 5646's `langtag`, so private-use tags (x-klingon) and grandfathered tags
/// (i-klingon, en-GB-oed) are refused (D-151), and so is a private-use subtag wherever it
/// stands: a language or extlang from `qaa` to `qtz`, or a private-use part, `-x-` and what
/// follows (D-366). Canonical case is lower case, with a script in title case and a region in
/// capitals.
public struct LanguageTag: Sendable, Hashable, CustomStringConvertible {
    /// American English (P-ENT-4).
    public static let americanEnglish = Self(checked: KitConstants.americanEnglish)

    /// The shortest subtag of a two- or three-letter language.
    private static let shortLanguage = 2

    /// The longest subtag of a two- or three-letter language, and the length of an extlang.
    private static let extlangLength = 3

    /// The length of a script subtag.
    private static let scriptLength = 4

    /// The most extlang subtags after a language.
    private static let mostExtlangs = 3

    /// The longest subtag of any kind.
    private static let longestSubtag = 8

    /// The shortest variant that starts with a letter.
    private static let shortestLetterVariant = 5

    /// The singleton that starts a private-use part.
    private static let privateUse = "x"

    /// The first and last private-use language subtags, `qaa` to `qtz` (RFC 5646 §2.2.1, D-366).
    private static let privateLanguages = "qaa"..."qtz"

    /// The separator between subtags.
    private static let separator: Character = "-"

    /// RFC 5646's regular grandfathered tags, which follow the grammar but are refused like the
    /// irregular ones it does not hold (D-151).
    private static let regularGrandfathered: Set<String> = [
        "art-lojban", "cel-gaulish", "no-bok", "no-nyn", "zh-guoyu", "zh-hakka", "zh-min",
        "zh-min-nan", "zh-xiang",
    ]

    /// The language subtags that no original-language pronunciation may have (D-151): English,
    /// in any region, and the codes for an undetermined language, several languages, and no
    /// linguistic content.
    private static let notOriginalLanguages: Set<String> = ["en", "und", "mul", "zxx"]

    /// The tag.
    public let code: String

    /// The tag.
    public var description: String { code }

    /// Whether this is American English (P-ENT-4).
    public var isAmericanEnglish: Bool { code == KitConstants.americanEnglish }

    /// The language subtag alone, without script, region, or variant: `pt` for `pt-BR`
    /// (D-129).
    public var languageSubtag: String {
        String(code.prefix { $0 != Self.separator })
    }

    /// Whether the tag may be the language of an original-language pronunciation: its language
    /// is not English, `und`, `mul`, or `zxx` (REQ-REC-3, D-151).
    public var isOriginalLanguage: Bool { !Self.notOriginalLanguages.contains(languageSubtag) }

    /// Checks a code; fails when it is not well-formed or not in canonical case.
    ///
    /// - Parameter code: The code, such as `fr` or `zh-Hans`.
    public init?(_ code: String) {
        guard Self.isWellFormed(code), !Self.regularGrandfathered.contains(code) else {
            return nil
        }
        self.code = code
    }

    /// Wraps a code known to be well-formed.
    ///
    /// - Parameter code: The code.
    private init(checked code: String) {
        self.code = code
    }

    /// Whether a code is a well-formed tag in canonical case.
    ///
    /// - Parameter code: The code.
    /// - Returns: True when it follows the grammar.
    private static func isWellFormed(_ code: String) -> Bool {
        let subtags = code.split(separator: separator, omittingEmptySubsequences: false)
            .map(String.init)
        guard let language = subtags.first, isLanguage(language) else {
            return false
        }
        var index = 1
        if language.count <= extlangLength {
            index = skip(subtags, from: index, upTo: mostExtlangs) { subtag in
                subtag.count == extlangLength && isLower(subtag)
            }
        }
        // D-366: a private-use language or extlang is refused wherever it stands.
        guard !subtags[..<index].contains(where: isPrivateLanguage) else {
            return false
        }
        index = skip(subtags, from: index, upTo: 1, where: isScript)
        index = skip(subtags, from: index, upTo: 1, where: isRegion)
        index = skip(subtags, from: index, upTo: subtags.count, where: isVariant)
        return isTail(Array(subtags[index...]))
    }

    /// Whether a subtag is a language: two to eight small letters.
    ///
    /// - Parameter subtag: The subtag.
    /// - Returns: True for a language.
    private static func isLanguage(_ subtag: String) -> Bool {
        (shortLanguage...longestSubtag).contains(subtag.count) && isLower(subtag)
    }

    /// Whether a language or extlang subtag is one of the private-use range, `qaa` to `qtz`.
    ///
    /// - Parameter subtag: The subtag, in small letters.
    /// - Returns: True for a private-use subtag.
    private static func isPrivateLanguage(_ subtag: String) -> Bool {
        subtag.count == extlangLength && privateLanguages.contains(subtag)
    }

    /// Whether a subtag is a script: four letters in title case.
    ///
    /// - Parameter subtag: The subtag.
    /// - Returns: True for a script.
    private static func isScript(_ subtag: String) -> Bool {
        guard subtag.count == scriptLength, let first = subtag.first else {
            return false
        }
        return subtag.allSatisfy(isASCIILetter) && first.isUppercase
            && isLower(String(subtag.dropFirst()))
    }

    /// Whether a subtag is a region: two capital letters, or three digits.
    ///
    /// - Parameter subtag: The subtag.
    /// - Returns: True for a region.
    private static func isRegion(_ subtag: String) -> Bool {
        if subtag.count == shortLanguage {
            return subtag.allSatisfy { isASCIILetter($0) && $0.isUppercase }
        }
        return subtag.count == extlangLength && subtag.allSatisfy(isASCIIDigit)
    }

    /// Whether a subtag is a variant: five to eight letters or digits, or a digit and three more.
    ///
    /// - Parameter subtag: The subtag.
    /// - Returns: True for a variant.
    private static func isVariant(_ subtag: String) -> Bool {
        guard isLowerAlphanumeric(subtag), let first = subtag.first else {
            return false
        }
        if (shortestLetterVariant...longestSubtag).contains(subtag.count) {
            return true
        }
        return subtag.count == scriptLength && isASCIIDigit(first)
    }

    /// Whether the subtags after the variants are extensions, with no private-use part (D-366).
    ///
    /// - Parameter subtags: The rest of the tag.
    /// - Returns: True when they follow the grammar.
    private static func isTail(_ subtags: [String]) -> Bool {
        var index = 0
        while index < subtags.count {
            let singleton = subtags[index]
            // D-366: a private-use part is refused.
            guard singleton.count == 1, isLowerAlphanumeric(singleton), singleton != privateUse
            else {
                return false
            }
            let end = skip(subtags, from: index + 1, upTo: subtags.count) { subtag in
                (shortLanguage...longestSubtag).contains(subtag.count)
                    && isLowerAlphanumeric(subtag)
            }
            guard end > index + 1 else {
                return false
            }
            index = end
        }
        return true
    }

    /// Steps over the subtags that match, up to a count.
    ///
    /// - Parameters:
    ///   - subtags: All subtags.
    ///   - start: Where to begin.
    ///   - most: The most subtags to step over.
    ///   - matches: Whether a subtag matches.
    /// - Returns: The index after the last one stepped over.
    private static func skip(
        _ subtags: [String], from start: Int, upTo most: Int, where matches: (String) -> Bool
    ) -> Int {
        var index = start
        while index < subtags.count, index - start < most, matches(subtags[index]) {
            index += 1
        }
        return index
    }

    /// Whether text is ASCII letters in lower case.
    ///
    /// - Parameter text: The text.
    /// - Returns: True when every character is a small ASCII letter.
    private static func isLower(_ text: String) -> Bool {
        text.allSatisfy { isASCIILetter($0) && $0.isLowercase }
    }

    /// Whether text is small ASCII letters and digits, and not empty.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for lower-case alphanumeric text.
    private static func isLowerAlphanumeric(_ text: String) -> Bool {
        !text.isEmpty
            && text.allSatisfy { isASCIIDigit($0) || (isASCIILetter($0) && $0.isLowercase) }
    }

    /// Whether a character is an ASCII letter.
    ///
    /// - Parameter character: The character.
    /// - Returns: True for A to Z or a to z.
    private static func isASCIILetter(_ character: Character) -> Bool {
        character.isASCII && character.isLetter
    }

    /// Whether a character is an ASCII digit.
    ///
    /// - Parameter character: The character.
    /// - Returns: True for 0 to 9.
    private static func isASCIIDigit(_ character: Character) -> Bool {
        character.isASCII && character.isNumber
    }
}
