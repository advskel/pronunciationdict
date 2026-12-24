import PronounceKit

/// How a meaning is written that the review adds, or that it gives another kind (REQ-REV-12,
/// D-455).
///
/// A line gives a spelling once for all of its meanings, so an answer does not say which of its
/// letters are capitals: *DEA* stands beside the surname *Dea*, and *antes* beside the town Antes.
internal struct MeaningCapitals: Sendable {
    /// The kinds that name an ordinary thing as often as one with a name of its own.
    private static let commonKinds: Set<EntryKind> = [.word, .medicine, .science]

    /// The kinds whose ordinary words Wiktionary has in small letters.
    private static let definedKinds: Set<EntryKind> = [.word, .science]

    /// What a description has before the language that a foreign word is from: "good, in Spanish".
    private static let ofLanguage = ", in "

    /// The spelling a line gives.
    private let heading: String

    /// The spelling's entries.
    private let entries: [Entry]

    /// The merge keys of the headwords that Wiktionary has in small letters.
    private let ordinaryWords: Set<ExactText>

    /// The spelling with its capitals: an entry's own, or each word's first letter in a capital.
    private var capitalized: String {
        let own = entries.map(\.spelling).filter(SpellingForm.hasCapital)
        return own.first { SpellingKeys.sameIgnoringCase($0, heading) } ?? own.first
            ?? NameCapitals.capitalized(heading)
    }

    /// Reads a spelling.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ordinaryWords: The merge keys of the headwords that Wiktionary has in small letters.
    internal init(_ spelling: ReviewSpelling, ordinaryWords: Set<ExactText>) {
        heading = spelling.question.spelling
        entries = spelling.group.entries
        self.ordinaryWords = ordinaryWords
    }

    /// Whether a text has a spelling as a word of its own, in these very letters.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - spelling: The spelling, of one word.
    /// - Returns: True for "Bartholin's glands" and *Bartholin*, false for *bartholin*.
    private static func has(_ text: String, word spelling: String) -> Bool {
        text.split { !$0.isLetter }.contains { $0 == spelling }
    }

    /// Whether a description says which language a word is from.
    ///
    /// - Parameter detail: The description.
    /// - Returns: True for "good, in Spanish", false for "knockout, in boxing".
    private static func isOfLanguage(_ detail: String) -> Bool {
        detail.ranges(of: ofLanguage).contains { range in
            detail[range.upperBound...].first?.isUppercase == true
        }
    }

    /// Whether the first letters of the names in a description spell the heading: *Nepa* is
    /// "National Environmental Policy Act, a US law".
    ///
    /// - Parameter detail: The description.
    /// - Returns: True when those of some capitalized words in a row do.
    private func isAcronym(of detail: String) -> Bool {
        guard heading.count >= PipelineConstants.shortestAcronym else {
            return false
        }
        let firsts = SpellingKeys.typedWords(detail).map { word in
            word.first.flatMap { $0.isUppercase ? String($0) : nil } ?? " "
        }
        return firsts.joined().contains(heading.uppercased())
    }

    /// Whether the word is written in small letters though the line's spelling is not: where
    /// Wiktionary has it so, or its description says it is a foreign word or has it so.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: Its kind.
    ///   - detail: Its description, if any.
    /// - Returns: False for a spelling in capitals only, and for one that its description writes
    ///   with the capital, as "Molotov cocktail" does.
    private func isSmall(_ spelling: String, kind: EntryKind, detail: String) -> Bool {
        guard !SpellingForm.hasOnlyCapitals(spelling), !Self.has(detail, word: spelling) else {
            return false
        }
        return isDefined(spelling, kind: kind) || Self.isOfLanguage(detail)
            || Self.has(detail, word: spelling.lowercased())
    }

    /// Whether Wiktionary has a word, or a thing of science, in small letters.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: Its kind.
    /// - Returns: True when it does.
    private func isDefined(_ spelling: String, kind: EntryKind) -> Bool {
        Self.definedKinds.contains(kind)
            && ordinaryWords.contains(ExactText(SpellingKeys.mergeKey(spelling)))
    }

    /// The spelling of a meaning that is added.
    ///
    /// One said by the names of its letters is in capitals: *DEA*. Of the others, what has a name
    /// of its own has its capitals, and a word, a medicine, or a thing of science the line's, or
    /// small letters where it is an ordinary word.
    ///
    /// - Parameters:
    ///   - addition: The meaning.
    ///   - kind: Its kind.
    /// - Returns: The spelling.
    internal func spelling(of addition: ReviewAddition, kind: EntryKind) -> String {
        let detail = addition.detail ?? ""
        if let letters = (try? AmericanIPA(addition.ipa))?.initialism(of: heading) {
            return letters
        }
        guard !isAcronym(of: detail) else {
            return heading.uppercased()
        }
        guard Self.commonKinds.contains(kind) else {
            return capitalized
        }
        return isSmall(heading, kind: kind, detail: detail) ? heading.lowercased() : heading
    }

    /// The spelling of an entry whose kind is put right: what is now something with a name of its
    /// own has its capitals, as in the merge (REQ-MRG-8, D-224), and what is now an ordinary word
    /// has none; a thing of science stays as its sources write it, as the planet *Earth* does.
    ///
    /// - Parameters:
    ///   - entry: The entry as it was.
    ///   - fix: The fix.
    /// - Returns: The spelling, its own where the fix gives no other kind.
    internal func spelling(of entry: Entry, fixedBy fix: ReviewFix) -> String {
        guard let kind = fix.kind.flatMap(EntryKind.init(code:)), kind != entry.kind else {
            return entry.spelling
        }
        let own = entry.spelling
        guard Self.commonKinds.contains(kind) else {
            guard !SpellingForm.hasCapital(own) else {
                return own
            }
            let known = entries.map(\.spelling).first { other in
                SpellingForm.hasCapital(other) && SpellingKeys.sameIgnoringCase(other, own)
            }
            return known ?? NameCapitals.capitalized(own)
        }
        return kind == .word && isDefined(own, kind: kind)
            && isSmall(own, kind: kind, detail: fix.detail ?? entry.detail ?? "")
            ? own.lowercased() : own
    }
}
