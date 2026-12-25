/// One word of a query of several words, as a name is built from them (REQ-WF-5, REQ-KEY-5).
public struct NameWord: Sendable, Hashable {
    /// The word as typed; its parts joined by hyphens are one word (D-301).
    public let text: String

    /// Whether a comma or a slash follows it.
    public let isBeforeBreak: Bool

    /// Whether a hyphen joins it to the next word, once a word is split at its hyphens (D-491).
    public let isBeforeHyphen: Bool

    /// The words between its hyphens, each with where it stands; itself alone without one.
    public var pieces: [Self] {
        let texts = text.split(whereSeparator: SpellingKeys.isHyphen)
            .map { String($0) }
            .filter { !SpellingKeys.searchKey($0).isEmpty }
        return texts.enumerated().map { place, piece in
            let isLast = place == texts.count - 1
            return Self(
                text: piece,
                isBeforeBreak: isLast && isBeforeBreak,
                isBeforeHyphen: isLast ? isBeforeHyphen : true
            )
        }
    }

    /// Makes a word.
    ///
    /// - Parameters:
    ///   - text: The word as typed.
    ///   - isBeforeBreak: Whether a comma or a slash follows it.
    ///   - isBeforeHyphen: Whether a hyphen joins it to the next word.
    public init(text: String, isBeforeBreak: Bool = false, isBeforeHyphen: Bool = false) {
        self.text = text
        self.isBeforeBreak = isBeforeBreak
        self.isBeforeHyphen = isBeforeHyphen
    }

    /// The words of a query, split as `SpellingKeys.wordFormWords(_:)` splits them.
    ///
    /// - Parameter query: The query as typed.
    /// - Returns: Its words, in order.
    public static func words(of query: String) -> [Self] {
        var words: [Self] = []
        // Each run between commas and slashes ends its last word.
        for run in query.unicodeScalars.split(whereSeparator: SpellingKeys.wordBreaks.contains) {
            let texts = SpellingKeys.wordFormWords(String(run))
            words += texts.enumerated().map { place, text in
                Self(text: text, isBeforeBreak: place == texts.count - 1)
            }
        }
        if let last = words.popLast() {
            words.append(Self(text: last.text))
        }
        return words
    }

    /// Whether a word of a name is a little one, which takes no stress (REQ-WF-8, P-WF-4,
    /// D-491): never its last word, nor one that opens it as a name of its own, *Al Gore*,
    /// though *Al-Kamil* begins with one.
    ///
    /// - Parameters:
    ///   - index: The word's place.
    ///   - words: The words of the name.
    /// - Returns: True for *of* in *Ludwig II of Bavaria*.
    public static func isLittle(at index: Int, of words: [Self]) -> Bool {
        let key = SpellingKeys.searchKey(words[index].text)
        guard index < words.count - 1, KitConstants.littleWords.contains(key) else {
            return false
        }
        return index > 0 || words[index].isBeforeHyphen
            || !KitConstants.namesWhenFirst.contains(key)
    }
}
