import Foundation
import PronounceKit

/// The lines of what a card names, as shown and as VoiceOver says them (REQ-UI-10, REQ-UI-11,
/// REQ-A11Y-1, D-396, D-406).
///
/// Contexts and details are dictionary text, placed in the sentence as they are, never read as
/// Markdown (REQ-SEC-4).
extension DisplayTexts {
    /// How a line is given.
    public enum Reading: Sendable {
        /// As the screen shows it: an AI's description ends with "(AI)".
        case shown

        /// As VoiceOver says it: an AI's description ends with ", written by AI".
        case spoken
    }

    /// REQ-UI-10: the button that closes a kind's full list.
    public static var showLess: LocalizedStringResource {
        LocalizedStringResource("Show less", comment: "REQ-UI-10: closes a kind's full list")
    }

    /// The tag of a line: its kind, and nothing else (REQ-UI-10, D-440).
    ///
    /// - Parameter line: The kind's meanings.
    /// - Returns: The tag, such as "Word" or "Language / People".
    public static func tag(of line: KindMeanings) -> String {
        kindName(of: line.kind)
    }

    /// A word's uses, each its parts of speech and, in parentheses, which use it is, joined by
    /// commas (REQ-UI-10, D-430, D-440).
    ///
    /// - Parameters:
    ///   - line: The kind's meanings.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "noun (fish), verb"; nil for a line without uses.
    public static func uses(of line: KindMeanings, _ reading: Reading = .shown) -> String? {
        let texts = line.uses.map { use -> String in
            let sense = senseText(of: [use.sense])
            guard let explainer = use.explainer else {
                return sense
            }
            let text = String(localized: explainedUse(sense, explainer))
            return use.isExplainerFromAI ? markedAsAI(text, reading) : text
        }
        return texts.isEmpty ? nil : joinedByCommas(texts)
    }

    /// What stands beside a line's tag: a word's uses, or what names the first meaning, after its
    /// spelling when the card's has other capitals (REQ-UI-10, D-530).
    ///
    /// - Parameters:
    ///   - line: The kind's meanings.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "Nancy, France", "noun (fish)", or "Route · surname"; nil for a
    ///   meaning that is only its kind and spelled as the card is.
    public static func mainTitle(of line: KindMeanings, _ reading: Reading = .shown) -> String? {
        if let uses = uses(of: line, reading) {
            return uses
        }
        guard let first = line.meanings.first else {
            return nil
        }
        let title = title(of: first, reading)
        guard let spelling = first.spellingBesideTag else {
            return title
        }
        return title.map { title in
            switch reading {
            case .shown:
                String(localized: spelledTitle(spelling, title))

            case .spoken:
                String(localized: commaJoin(spelling, title))
            }
        } ?? spelling
    }

    /// What stands under a line's tag: its first meaning's detail, without the years at its end,
    /// and the names of the next ones, P-CAT-7 in all (REQ-UI-10).
    ///
    /// - Parameters:
    ///   - line: The kind's meanings.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "American actor; also Don Swayze"; nil when there is none.
    public static func underTitle(of line: KindMeanings, _ reading: Reading = .shown) -> String? {
        let besideTag = line.namesFirstBesideTag ? 1 : 0
        let main = line.meanings.prefix(besideTag).first.flatMap { meaning in
            meaning.detailBesideTitle.map { detail in
                let short = withoutYears(detail)
                return meaning.isDetailFromAI ? markedAsAI(short, reading) : short
            }
        }
        let others = line.shown.dropFirst(besideTag).compactMap { title(of: $0, reading) }
        let also = others.isEmpty ? nil : String(localized: alsoText(joinedBySemicolons(others)))
        let parts = [main, also].compactMap(\.self)
        return parts.isEmpty ? nil : joinedBySemicolons(parts)
    }

    /// A description without a last part in parentheses that holds a digit, a person's years
    /// (REQ-UI-10).
    ///
    /// - Parameter detail: The description.
    /// - Returns: "American actor" for "American actor (1952–2009)".
    internal static func withoutYears(_ detail: String) -> String {
        guard detail.last == ")", let start = detail.lastIndex(of: "("),
            detail[start...].contains(where: \.isNumber)
        else {
            return detail
        }
        let kept = detail[..<start].trimmingCharacters(in: .whitespaces)
        return kept.isEmpty ? detail : kept
    }

    /// What names a meaning beside a sound of "Also said" (REQ-UI-11): a split word's parts of
    /// speech, else its title, else its kind.
    ///
    /// A label the card's own sound lost is about that sound, so it does not stand here (D-422).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - label: The label `local` or `self` it gives the sound, if any.
    /// - Returns: The name, such as "noun" or "Lancaster, Ohio (local)".
    internal static func name(of meaning: CardMeaning, labeled label: PronunciationLabel?)
        -> String
    {
        let name =
            meaning.sense.isEmpty
            ? unlabeledTitle(of: meaning, .shown) ?? kindName(of: meaning.kind)
            : senseText(of: [meaning.sense])
        return labeled(name, label)
    }

    /// What names a meaning after its kind: its context, or its detail in the context's place,
    /// marked when the AI wrote it.
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text; nil for a meaning that is only its kind.
    private static func unlabeledTitle(of meaning: CardMeaning, _ reading: Reading) -> String? {
        let isFromAI = meaning.showsDetailAsTitle && meaning.isDetailFromAI
        return meaning.title.map { isFromAI ? markedAsAI($0, reading) : $0 }
    }

    /// A meaning's name with the label `local` or `self` it gives a sound (REQ-UI-11).
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - label: The label, if any.
    /// - Returns: The text, such as "Lancaster, Ohio (local)"; the name for any other label.
    private static func labeled(_ name: String, _ label: PronunciationLabel?) -> String {
        switch label {
        case .local:
            String(localized: localText(name))

        case .own:
            String(localized: ownPronunciationText(name))

        default:
            name
        }
    }

    /// What names a meaning after its kind: its context, or its detail in the context's place,
    /// then the label the card's pronunciation lost (REQ-UI-10, REQ-UI-11).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "Worcester, Massachusetts (local)"; nil for a meaning that
    ///   is only its kind.
    public static func title(of meaning: CardMeaning, _ reading: Reading = .shown) -> String? {
        unlabeledTitle(of: meaning, reading).map { labeled($0, meaning.lostLabel) }
    }

    /// The detail of a meaning whose context names it (REQ-UI-10).
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The detail, marked when the AI wrote it (D-406); nil when there is none, or
    ///   when `title(of:_:)` gives it.
    public static func detail(of meaning: CardMeaning, _ reading: Reading = .shown) -> String? {
        meaning.detailBesideTitle.map { detail in
            meaning.isDetailFromAI ? markedAsAI(detail, reading) : detail
        }
    }

    /// The line of what a favorite names: its card's first, or, when its copy cannot be read, its
    /// kind, then its context if it has one, as its row keeps them (REQ-UI-17, D-251, R3-7).
    ///
    /// - Parameter favorite: The favorite.
    /// - Returns: The line; nil for a guess's card, which names nothing.
    public static func names(of favorite: FavoriteItem) -> KindMeanings? {
        guard let card = favorite.card else {
            let row = CardMeaning(kind: favorite.key.kind, context: favorite.key.context)
            return KindMeanings(kind: row.kind, meanings: [row])
        }
        return card.names.first
    }

    /// The button under a kind's line that opens the full list of its meanings (REQ-UI-10).
    ///
    /// - Parameter line: The kind's meanings, more than P-CAT-7.
    /// - Returns: The text, such as "16 more".
    public static func moreButton(for line: KindMeanings) -> String {
        moreButton(count: line.hiddenCount)
    }

    /// The button that opens what a card does not show at first (REQ-UI-10, REQ-UI-11).
    ///
    /// - Parameter count: How many wait.
    /// - Returns: The text, such as "3 more".
    public static func moreButton(count: Int) -> String {
        String(localized: moreText(count.formatted()))
    }

    /// What VoiceOver says for a line of what a card names: its kind and names, then what stands
    /// under them (REQ-A11Y-1).
    ///
    /// - Parameter line: The line.
    /// - Returns: The text, such as "Person, Patrick Swayze, American actor".
    public static func spokenLine(of line: KindMeanings) -> String {
        joinedByCommas(
            [
                spokenKindName(of: line.kind), mainTitle(of: line, .spoken),
                underTitle(of: line, .spoken),
            ].compactMap(\.self))
    }

    /// What stands beside the tag at the head of a kind's full list: a word's uses, or the first
    /// meaning's spelling when the card's has other capitals (REQ-UI-10, D-530).
    ///
    /// - Parameters:
    ///   - line: The kind's meanings.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "noun (fish)" or "Turkey"; nil when there is none.
    public static func headTitle(of line: KindMeanings, _ reading: Reading = .shown) -> String? {
        uses(of: line, reading) ?? line.meanings.first?.spellingBesideTag
    }

    /// What VoiceOver says at the head of a kind's full list: its kind, and what stands beside its
    /// tag (REQ-A11Y-1).
    ///
    /// - Parameter line: The kind's meanings.
    /// - Returns: The text, such as "Person" or "Word, noun (fish)".
    public static func spokenHead(of line: KindMeanings) -> String {
        joinedByCommas(
            [spokenKindName(of: line.kind), headTitle(of: line, .spoken)].compactMap(\.self))
    }

    /// What VoiceOver says for the button that opens or closes a kind's full list: its text, then
    /// the kind (REQ-A11Y-1).
    ///
    /// - Parameters:
    ///   - line: The kind's meanings.
    ///   - isOpen: Whether the list is open, so that the button closes it.
    /// - Returns: The label, such as "16 more, Person" or "Show less, Person".
    public static func spokenListButton(for line: KindMeanings, isOpen: Bool) -> String {
        let text = isOpen ? String(localized: showLess) : moreButton(for: line)
        return String(localized: commaJoin(text, spokenKindName(of: line.kind)))
    }

    /// Joins parts with commas: a word's uses, or what VoiceOver says of a line (REQ-UI-10,
    /// REQ-A11Y-1).
    ///
    /// - Parameter parts: The parts.
    /// - Returns: The text; empty for no part.
    internal static func joinedByCommas(_ parts: [String]) -> String {
        parts.dropFirst().reduce(parts.first ?? "") { line, part in
            String(localized: commaJoin(line, part))
        }
    }

    /// Joins parts with semicolons: a line's meanings, or a pronunciation's notes (REQ-UI-10,
    /// REQ-UI-11).
    ///
    /// - Parameter parts: The parts.
    /// - Returns: The text; empty for no part.
    internal static func joinedBySemicolons(_ parts: [String]) -> String {
        parts.dropFirst().reduce(parts.first ?? "") { line, part in
            String(localized: semicolonJoin(line, part))
        }
    }

    /// A detail the AI wrote, with its mark (D-406).
    ///
    /// - Parameters:
    ///   - detail: The detail.
    ///   - reading: Whether the text is shown or spoken.
    /// - Returns: The text, such as "Country in Europe (AI)".
    private static func markedAsAI(_ detail: String, _ reading: Reading) -> String {
        switch reading {
        case .shown:
            String(localized: byAIText(detail))

        case .spoken:
            String(localized: spokenByAIText(detail))
        }
    }
}
