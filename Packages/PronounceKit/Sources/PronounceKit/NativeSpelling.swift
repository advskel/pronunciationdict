import Foundation

/// How an entry's own language writes it, in that language's script and with its accents
/// (REQ-ENT-10, D-472).
public struct NativeSpelling: Sendable, Hashable {
    /// The languages written in simplified and in traditional characters.
    private static let twoScripted: Set<String> = ["zh", "yue"]

    /// Foundation's transform of traditional characters into simplified ones.
    ///
    /// It is for Chinese alone: it would also change the characters that Japanese keeps (高橋).
    private static let simplifying = StringTransform("Hant-Hans")

    /// The two invisible joiners, U+200C and U+200D, which some scripts are written with: Persian
    /// حسین‌زاده (*Hosseinzadeh*) needs the first (D-499).
    private static let joiners: Set<Unicode.Scalar> = ["\u{200C}", "\u{200D}"]

    /// The spelling; for Chinese in simplified characters where the traditional form is given too.
    public let text: String

    /// The same in traditional Chinese characters, only where they differ (D-474).
    public let traditional: String?

    /// Makes a spelling, which the entry or the record that holds it checks.
    ///
    /// - Parameters:
    ///   - text: The spelling.
    ///   - traditional: The form in traditional characters, if it differs.
    public init(_ text: String, traditional: String? = nil) {
        self.text = text
        self.traditional = traditional
    }

    /// A word as its language writes it, a Chinese one in simplified characters (D-474).
    ///
    /// The traditional form is given only for a word written in it, since the way back from the
    /// simplified one is not certain (范 is also 範).
    ///
    /// - Parameters:
    ///   - word: The word as a source writes it.
    ///   - language: Its language.
    /// - Returns: The spelling, with the word itself as the traditional form where the two differ.
    public static func simplified(_ word: String, language: LanguageTag) -> Self {
        guard twoScripted.contains(language.languageSubtag),
            let simplified = word.applyingTransform(simplifying, reverse: false),
            simplified != word
        else {
            return Self(word)
        }
        return Self(simplified, traditional: word)
    }

    /// Checks one of the two texts.
    ///
    /// A joiner is allowed here alone, and only between two other characters (D-499).
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - field: The field it is in.
    /// - Throws: `EntryError` for text that breaks a rule or is too long.
    private static func check(_ text: String, field: String) throws(EntryError) {
        let scalars = text.unicodeScalars
        let runs = scalars.split(omittingEmptySubsequences: false, whereSeparator: joiners.contains)
        guard runs.count == 1 || !runs.contains(where: \.isEmpty) else {
            throw .controlCharacter(field)
        }
        var visible = String.UnicodeScalarView()
        visible.append(contentsOf: scalars.filter { !joiners.contains($0) })
        try Entry.checkText(String(visible), field: field)
        guard text.count <= KitConstants.longestNativeSpelling else {
            throw .invalidNativeForm(field)
        }
    }

    /// Whether the spelling tells more than another does: it differs in more than capitals
    /// (REQ-MRG-13, REQ-UI-11).
    ///
    /// - Parameter spelling: The entry's or the card's spelling.
    /// - Returns: False when the two are alike but for their capitals.
    public func isShown(beside spelling: String) -> Bool {
        text.lowercased() != spelling.lowercased()
    }

    /// Checks the rules of REQ-ENT-10: the text rules of REQ-REC-3, P-ENT-10, no native spelling
    /// for American English, and a traditional form for Chinese alone and only where it differs.
    ///
    /// - Parameter language: The pronunciation's language.
    /// - Throws: `EntryError` for the first rule it breaks.
    internal func check(language: LanguageTag) throws(EntryError) {
        guard !language.isAmericanEnglish else {
            throw .invalidNativeForm("written")
        }
        try Self.check(text, field: "written")
        guard let traditional else {
            return
        }
        try Self.check(traditional, field: "traditional")
        guard Self.twoScripted.contains(language.languageSubtag), traditional != text else {
            throw .invalidNativeForm("traditional")
        }
    }
}
