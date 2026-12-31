import PronounceKit

/// Fits the whole names of well-known people, which the AI says, to what the sources say of the
/// same people (REQ-MRG-16, D-534).
///
/// Wikipedia says *Einstein* of Albert Einstein, and the AI his whole name: the whole name takes
/// Wikipedia's sound for the surname, and alone is found by "albert einstein". A source's other
/// name, *Symere Bysil* of Lil Uzi Vert, stays beside it. Like `SamePeopleStep`, it comes after the
/// review, whose answers know an entry by its spelling and its sounds.
internal struct WholeNameStep {
    /// The mark of the main stress.
    private static let main = "ˈ"

    /// The mark of a secondary stress.
    private static let secondary = "ˌ"

    /// The title of the English article about each person of Wikidata, by name.
    internal let articles: [ExactText: String]

    /// The name by which a person was asked, by the spelling that is shown, where the two differ
    /// (D-537).
    internal let asked: [ExactText: String]

    /// What tells the well-known people whom only the AI says.
    internal let evidence: CategoryEvidence

    /// The words of a spelling, as search keys.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The keys.
    private static func words(of spelling: String) -> [String] {
        spelling.split(separator: " ").map { SpellingKeys.searchKey(String($0)) }
    }

    /// Where some words stand together in others.
    ///
    /// - Parameters:
    ///   - part: The words.
    ///   - whole: The others.
    /// - Returns: The place of the first; the last such place, since a surname ends a name; nil
    ///   when they do not.
    private static func start(of part: [String], in whole: [String]) -> Int? {
        guard !part.isEmpty, part.count < whole.count else {
            return nil
        }
        return (0...(whole.count - part.count)).last { start in
            Array(whole[start..<(start + part.count)]) == part
        }
    }

    /// A word's sound with the stress that its place in a whole name asks for.
    ///
    /// - Parameters:
    ///   - sound: The sound of one word.
    ///   - isLast: Whether the word ends the name, which has the main stress there.
    /// - Returns: The sound, with a secondary stress in the place of the main one before the end.
    private static func stressed(_ sound: Substring, isLast: Bool) -> String {
        guard sound.contains(main) else {
            return (isLast ? main : secondary) + sound.replacing(secondary, with: "")
        }
        return isLast ? String(sound) : String(sound.replacing(main, with: secondary))
    }

    /// The texts by which a source may know a person, each as it is in small letters: the name, the
    /// label, and the title of the article, with its parentheses, since *Jim Jordan (actor)* is not
    /// the best known Jim Jordan.
    ///
    /// - Parameter entry: The whole name.
    /// - Returns: The texts.
    private func texts(of entry: Entry) -> [String] {
        [entry.spelling, entry.context, articles[ExactText(entry.spelling)] ?? ""]
            .filter { !$0.isEmpty }
            .map(SpellingKeys.mergeKey)
    }

    /// Applies the step.
    ///
    /// - Parameter outcome: The entries, in `sort` order, with their further spellings.
    /// - Returns: The same with the whole names fitted; each part of one without the whole name's
    ///   keys.
    internal func apply(to outcome: SamePeopleStep.Outcome) -> SamePeopleStep.Outcome {
        var outcome = outcome
        var entries = outcome.entries
        var wholes: [ExactText: Int] = [:]
        for (place, entry) in entries.enumerated() where evidence.isKnownPerson(entry) {
            if let name = asked[ExactText(entry.spelling)] {
                outcome.further[place, default: []].append(name)
            }
            for text in texts(of: entry) where wholes[ExactText(text)] == nil {
                wholes[ExactText(text)] = place
            }
        }
        for (place, entry) in entries.enumerated()
        where entry.kind == .person && !entry.context.isEmpty && !evidence.isKnownPerson(entry) {
            guard let whole = wholes[ExactText(SpellingKeys.mergeKey(entry.context))] else {
                continue
            }
            let title = WikidataTable.bare(entry.context)
            // The article's title is as good a name, where Wikidata spells the person otherwise.
            if SpellingKeys.searchKey(title) != SpellingKeys.searchKey(entries[whole].spelling) {
                outcome.titles[whole] = title
            }
            entries[whole] = fitted(entries[whole], to: entry)
            let part = Self.words(of: entry.spelling)
            if Self.start(of: part, in: Self.words(of: title)) != nil {
                let own = entries[whole]
                let names = [
                    title, own.spelling, own.context, asked[ExactText(own.spelling)] ?? "",
                ]
                outcome.covered[place, default: []].formUnion(names.map(SpellingKeys.searchKey))
            }
        }
        return SamePeopleStep.Outcome(
            entries: entries,
            further: outcome.further,
            titles: outcome.titles,
            covered: outcome.covered)
    }

    /// A whole name with what a source says of the person.
    ///
    /// - Parameters:
    ///   - entry: The whole name.
    ///   - source: The source's entry.
    /// - Returns: The whole name with the source's sound for the part that it says, and its
    ///   description where there is none; as it was where that breaks a rule.
    private func fitted(_ entry: Entry, to source: Entry) -> Entry {
        var entry = entry
        if entry.detail == nil, let detail = source.detail {
            entry =
                (try? entry.with(detail: detail, isDetailFromAI: source.isDetailFromAI)) ?? entry
        }
        let names = Self.words(of: entry.spelling)
        let part = Self.words(of: source.spelling)
        guard let start = Self.start(of: part, in: names),
            let said = source.pronunciations.first(where: \.language.isAmericanEnglish),
            said.sources != [PipelineConstants.generated]
        else {
            return entry
        }
        let sounds = said.ipa.split(separator: " ")
        guard sounds.count == part.count else {
            return entry
        }
        let changed = entry.pronunciations.map { own -> Pronunciation in
            var words = own.ipa.split(separator: " ").map(String.init)
            guard own.language.isAmericanEnglish, words.count == names.count,
                !own.sources.contains(PipelineConstants.override)
            else {
                return own
            }
            for (offset, sound) in sounds.enumerated() {
                words[start + offset] = Self.stressed(
                    sound, isLast: start + offset == names.count - 1)
            }
            return (try? own.with(ipa: words.joined(separator: " "))) ?? own
        }
        var kept: [Pronunciation] = []
        for sound in changed
        where !kept.contains(where: { $0.ipa == sound.ipa && $0.language == sound.language }) {
            kept.append(sound)
        }
        return (try? entry.with(pronunciations: kept)) ?? entry
    }
}
