import Foundation
import PronounceKit

/// The letters of a name that goes into a list to ask: composed, and in Latin letters (D-494,
/// R8-32).
internal enum NameLetters {
    /// The Greek and Cyrillic letters that look like a Latin one, with the letter they look like.
    private static let lookalikes: [Unicode.Scalar: Unicode.Scalar] = {
        let pairs =
            "ΑA ΒB ΕE ΖZ ΗH ΙI ΚK ΜM ΝN ΟO ΡP ΤT ΥY ΧX αa ιi κk νv οo ρp υu χx "
            + "АA ВB СC ЕE НH ІI ЈJ КK МM ОO РP ЅS ТT УY ХX аa сc еe іi јj оo рp ѕs уy хx "
            + "ЁË ЇÏ ёë їï һh ԁd ԛq ԝw"
        let letters = Array(pairs.unicodeScalars.filter { scalar in scalar != " " })
        let places = stride(from: 0, to: letters.count, by: Self.pair)
        return Dictionary(uniqueKeysWithValues: places.map { (letters[$0], letters[$0 + 1]) })
    }()

    /// The letters of a pair in the table above: the one replaced and the one that replaces it.
    private static let pair = 2

    /// The first scalar that is not ASCII.
    private static let beyondASCII: UInt8 = 0x80

    /// The letters, besides the Latin ones, that Arabic, Hawaiian, and Uzbek names have: ʹ, ʻ, ʼ,
    /// ʽ, ʾ, and ʿ.
    private static let modifiers = "\u{02B9}\u{02BB}\u{02BC}\u{02BD}\u{02BE}\u{02BF}"

    /// The signs that no name has, but a title or a list of names (D-521).
    ///
    /// *Category:Ki Daophet*, *Aliyeva/Alieva*, *Wang?Fu*.
    private static let titleSigns: Set<Character> = ["/", ":", "?", "(", ")"]

    /// The Swedish short form with which *J:son* and *Ax:son* are names.
    private static let shortSon = ":son"

    /// Further signs that no name of one word has: *Debatty, Pierre*, *Pasha"@en*.
    ///
    /// A well-known person's label may have the first two: *Charlene, Princess of Monaco*.
    private static let otherSigns: Set<Character> = [",", "\"", "@", "_", "^"]

    /// Whether a spelling is no name of one word, but a title or several names (D-521).
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: True for *Aliyeva/Alieva* and *Debatty, Pierre*.
    internal static func isNoName(_ spelling: String) -> Bool {
        isTitle(spelling) || spelling.contains(where: otherSigns.contains)
    }

    /// Whether a label has a sign that no person's name has (D-521).
    ///
    /// - Parameter label: The label.
    /// - Returns: True for *Borommapan / Maha Thammaracha IV*.
    internal static func isTitle(_ label: String) -> Bool {
        label.replacing(shortSon, with: "").contains(where: titleSigns.contains)
    }

    /// A name composed as Unicode's canonical composition has it, without the ties of a library's
    /// romanization (*Li︠u︡ben*), and with each Greek or Cyrillic letter that looks like a Latin
    /// one replaced when the name has Latin letters.
    ///
    /// - Parameter name: The name as a source has it.
    /// - Returns: The name that is asked: *Αrda Güler* with a Greek capital alpha is *Arda Güler*.
    internal static func prepared(_ name: String) -> String {
        // Almost every name is in ASCII, which is composed and has no such letter.
        guard !name.utf8.allSatisfy({ $0 < beyondASCII }) else {
            return name
        }
        let composed = SpellingKeys.composed(SpellingKeys.withoutTies(name))
        guard WritingScript.hasLatin(composed) else {
            return composed
        }
        var replaced = String.UnicodeScalarView()
        for scalar in composed.unicodeScalars {
            replaced.append(lookalikes[scalar] ?? scalar)
        }
        return SpellingKeys.composed(String(replaced))
    }

    /// Whether every letter of a name is Latin, or one of the modifier letters of other names.
    ///
    /// - Parameter name: The name.
    /// - Returns: False for a letter of another script, such as the Kannada of a title.
    internal static func isLatin(_ name: String) -> Bool {
        name.range(
            of: "[\\p{L}--[\\p{sc=Latn}\(modifiers)]]", options: .regularExpression) == nil
    }
}
