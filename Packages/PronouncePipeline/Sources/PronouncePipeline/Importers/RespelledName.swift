import PronounceKit

/// A name as the two respelling sources write it before its respelling, read as D-176 says.
///
/// "Surname, Given" gives the context "Given Surname" (P-ENT-5). Text in brackets or quotes and a
/// slash with what follows it up to the comma are dropped; Jr., Sr., II, III, or IV after a second
/// comma follows the name; a comma with nothing after it is dropped; a dash standing alone and a
/// word of digits are dropped (R2-20). Any other second comma, or a parenthesis, makes the name
/// unreadable, and the row is rejected rather than guessed (REQ-IMP-2).
internal struct RespelledName: Equatable {
    /// The suffixes that may follow a second comma (D-176).
    private static let suffixes: Set<String> = ["Jr.", "Sr.", "II", "III", "IV"]

    /// The pairs whose text is dropped: brackets and quotes.
    private static let droppedPairs: [(open: Character, close: Character)] = [
        ("[", "]"), ("\"", "\""), ("\u{201C}", "\u{201D}"),
    ]

    /// The characters that make a name unreadable once the dropped text is gone.
    private static let unreadable: Set<Character> = [
        "(", ")", "[", "]", "\"", "\u{201C}", "\u{201D}",
    ]

    /// The comma between surname and given name.
    private static let comma: Character = ","

    /// The slash before an alternative.
    private static let slash: Character = "/"

    /// What separates syllables in a respelling (`03` §3.6).
    private static let syllableHyphen = "-"

    /// One more than the most parts after the surname: the given name and a suffix.
    private static let mostParts = 3

    /// The name in its natural order, which is the entry's context: "Given Surname", or the
    /// name as written when it has no comma.
    internal let context: String

    /// The surname as written before the comma, or nil when the name has no comma.
    internal let surname: String?

    /// The number of words of the context, between spaces.
    internal var wordCount: Int {
        context.split(separator: " ").count
    }

    /// Reads a name.
    ///
    /// - Parameter written: The name as the source writes it; nil when D-176 cannot read it.
    internal init?(_ written: String) {
        guard let plain = Self.droppingPairs(written),
            !plain.contains(where: Self.unreadable.contains)
        else {
            return nil
        }
        var parts = plain.split(separator: Self.comma, omittingEmptySubsequences: false)
            .map { Self.withoutAlternatives(String($0)) }
        while parts.count > 1, parts.last?.isEmpty == true {
            parts.removeLast()
        }
        guard !parts.contains(where: \.isEmpty) else {
            return nil
        }
        guard let lastName = parts.first else {
            return nil
        }
        let rest = parts.dropFirst()
        if rest.isEmpty {
            self.context = lastName
            self.surname = nil
            return
        }
        guard let given = rest.first, rest.count < Self.mostParts,
            rest.count == 1 || Self.suffixes.contains(rest.last ?? "")
        else {
            return nil
        }
        // D-176: Jr., Sr., II, III, or IV after a second comma follows the name.
        self.context = ([given, lastName] + rest.dropFirst()).joined(separator: " ")
        self.surname = lastName
    }

    /// Text with its bracketed and quoted parts dropped.
    ///
    /// - Parameter text: The name.
    /// - Returns: The rest, or nil when a pair is never closed.
    private static func droppingPairs(_ text: String) -> String? {
        var result = text
        for pair in droppedPairs {
            while let open = result.firstIndex(of: pair.open) {
                let after = result.index(after: open)
                guard let close = result[after...].firstIndex(of: pair.close) else {
                    return nil
                }
                result.removeSubrange(open...close)
            }
        }
        return result
    }

    /// One part of the name, without a slash and what follows it, with single spaces.
    ///
    /// A dash with a space beside it and a word of digits only, such as a year, are not part of
    /// a name and are dropped (R2-20): "Deb –" is "Deb", "Benjamin 2019 Netanyahu" is
    /// "Benjamin Netanyahu".
    ///
    /// - Parameter part: The part between commas.
    /// - Returns: The part, trimmed.
    private static func withoutAlternatives(_ part: String) -> String {
        let kept =
            part.split(separator: slash, maxSplits: 1, omittingEmptySubsequences: false)
            .first ?? ""
        return kept.split(whereSeparator: \.isWhitespace)
            .map(withoutEdgeDashes)
            .filter { word in !word.isEmpty && !word.allSatisfy(\.isNumber) }
            .joined(separator: " ")
    }

    /// A word without the dashes at its ends, which a space stands beside (R2-20).
    ///
    /// - Parameter word: The word.
    /// - Returns: The word, empty when it was only dashes.
    private static func withoutEdgeDashes(_ word: Substring) -> String {
        var kept = word
        while let first = kept.first, SpellingKeys.isHyphen(first) {
            kept.removeFirst()
        }
        while let last = kept.last, SpellingKeys.isHyphen(last) {
            kept.removeLast()
        }
        return String(kept)
    }

    /// Lines a respelling up with the name (D-196): a respelling with more pieces between spaces
    /// than the name has words is joined into one word, its spaces read as syllable hyphens, when
    /// the name is one word, and refused otherwise, since which syllables belong to which word
    /// would be a guess.
    ///
    /// The name's words are counted between spaces and hyphens, as P-KEY-5 splits them, since
    /// REQ-IMP-4 lines up each part of a hyphenated word with a piece of its own (*Al-Rahim*,
    /// "ahl rah-HEEM"). Only pieces with a letter count: a dash standing alone between words is
    /// no piece. VOA's hyphen between spaces is joined before (*Charles de Gaulle*,
    /// "SHAHRL duh - GOHL" is "SHAHRL duh-GOHL", D-366).
    ///
    /// - Parameter respelling: The respelling, with single spaces.
    /// - Returns: The respelling to read, or nil when it does not line up.
    internal func lined(_ respelling: String) -> String? {
        let pieces = respelling.split(whereSeparator: \.isWhitespace)
            .filter { $0.contains(where: \.isLetter) }
        let words = context.split { $0.isWhitespace || SpellingKeys.isHyphen($0) }
            .count
        guard pieces.count > words else {
            return respelling
        }
        return words == 1 ? pieces.joined(separator: Self.syllableHyphen) : nil
    }
}
