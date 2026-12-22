import PronounceKit

/// Which of an article's words a template pronounces, and what the article is named for
/// (REQ-IMP-4, D-165, D-204, D-411, D-416, D-420).
extension WikipediaArticle {
    /// Whether a template stands inside an infobox.
    ///
    /// - Parameter template: The template.
    /// - Returns: True when its outermost template is an infobox.
    internal static func isInInfobox(_ template: WikiTemplate) -> Bool {
        template.outermost.map { outermost in
            WikipediaKind.isInfobox(WikiTemplate.fold(outermost))
        } ?? false
    }

    /// The names a template's spelling is found among: the bold terms before it, nearest first,
    /// or the lead's first bold term for a template in an infobox field (D-165, D-166).
    ///
    /// For a person, the article's title without its parenthesized part comes first (D-204).
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - bolds: The lead's bold terms.
    ///   - characters: The lead's characters.
    ///   - title: The article's title.
    ///   - kind: The article's kind.
    /// - Returns: The names, with the abbreviation right before the template if there is one.
    internal static func names(
        for template: WikiTemplate,
        bolds: [BoldTerm],
        in characters: [Character],
        title: String,
        kind: EntryKind
    ) -> WikipediaArticleNames {
        let raw =
            isInInfobox(template)
            ? Array(bolds.prefix(1).map(\.text))
            : bolds.filter { $0.end <= template.start }.reversed().map(\.text)
        let plain = raw.compactMap(WikipediaText.plain)
        return WikipediaArticleNames(
            raw: raw,
            plain: (kind == .person ? [WikipediaKind.withoutParentheses(title)] : []) + plain,
            abbreviation: abbreviation(before: template, bolds: bolds, in: characters)
        )
    }

    /// The abbreviation that stands right before a template, which the template may pronounce
    /// though its letters do not begin and end the sounds: ˈsɪfiəs after *CFIUS* (D-416).
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - bolds: The lead's bold terms.
    ///   - characters: The lead's characters.
    /// - Returns: The nearest bold term before the template, when it is written in capitals only
    ///   and nothing but signs and a word such as "pronounced" stands between; nil otherwise.
    private static func abbreviation(
        before template: WikiTemplate, bolds: [BoldTerm], in characters: [Character]
    ) -> String? {
        guard !isInInfobox(template), let bold = bolds.last(where: { $0.end <= template.start }),
            let text = WikipediaText.plain(bold.text), isAbbreviation(text)
        else {
            return nil
        }
        let words = String(characters[bold.end..<template.start])
            .split { !$0.isLetter }
            .map { $0.lowercased() }
        return words.allSatisfy(PipelineConstants.wordsBeforePronunciation.contains) ? text : nil
    }

    /// Whether a term is written as an abbreviation: one word of capitals, digits, and signs, at
    /// least two of them capitals or digits (D-416).
    ///
    /// - Parameter text: The term.
    /// - Returns: True for *CFIUS*, *R2-D2*, and *K/DA*.
    private static func isAbbreviation(_ text: String) -> Bool {
        let counted = text.filter { $0.isLetter || $0.isNumber }
        return counted.count > 1 && counted.contains(where: \.isLetter)
            && counted.allSatisfy { $0.isNumber || $0.isUppercase }
            && !text.contains(where: \.isWhitespace)
    }

    /// The word an article pronounces when its lead writes the plural and its title the
    /// singular: ˈskwɝəl after *Squirrels* is *Squirrel* (D-416).
    ///
    /// - Parameters:
    ///   - spelling: The word found.
    ///   - title: The article's title.
    ///   - ipa: The pronunciation.
    /// - Returns: The word without its last s or es when that is the title and the sound ends in
    ///   neither s nor z; else the word.
    internal static func singular(of spelling: String, title: String, ipa: AmericanIPA) -> String {
        guard let last = ipa.phonemesByWord.last?.last,
            !PipelineConstants.pluralSounds.contains(last)
        else {
            return spelling
        }
        let key = SpellingKeys.searchKey(WikipediaKind.withoutParentheses(title))
        for ending in PipelineConstants.pluralEndings
        where spelling.lowercased().hasSuffix(ending) {
            let singular = String(spelling.dropLast(ending.count))
            if SpellingKeys.searchKey(singular) == key {
                return singular
            }
        }
        return spelling
    }

    /// Whether a transcription lacks the r at the end of a word that has one, as British ones do:
    /// ˈwɑltə for *Walter* (D-417).
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - spelling: The word.
    /// - Returns: True when the word ends in a vowel letter and r, or re, and the pronunciation in
    ///   a vowel that Americans say with an r there, with no ɹ before it, as *Tampere* has.
    internal static func lacksFinalR(_ ipa: AmericanIPA, spelling: String) -> Bool {
        let sounds = ipa.phonemesByWord.last ?? []
        guard let last = sounds.last, PipelineConstants.vowelsBeforeSilentR.contains(last),
            sounds.dropLast().last != PipelineConstants.rhotic
        else {
            return false
        }
        let letters = SpellingKeys.searchKey(spelling)
        guard let ending = PipelineConstants.rhoticEndings.first(where: letters.hasSuffix) else {
            return false
        }
        return letters.dropLast(ending.count).last.map(PipelineConstants.vowelLetters.contains)
            == true
    }

    /// What an article is named for in place of its title, when the title says something about
    /// its subject (D-411, D-420): the spelling for *List of cemeteries in Idaho* and *History of
    /// Norfolk*, and the person for *Disappearance of Etan Patz*.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - spelling: The spelling it pronounces.
    /// - Returns: The subject, or nil when the title names it.
    internal static func subject(of title: String, spelling: String) -> String? {
        if PipelineConstants.listTitleBeginnings.contains(where: title.hasPrefix) {
            return spelling
        }
        guard let beginning = PipelineConstants.fateTitleBeginnings.first(where: title.hasPrefix)
        else {
            return nil
        }
        let person = WikipediaKind.withoutParentheses(String(title.dropFirst(beginning.count)))
        let words = Set(SpellingKeys.tokens(person))
        return SpellingKeys.tokens(spelling).allSatisfy(words.contains) ? person : nil
    }
}
