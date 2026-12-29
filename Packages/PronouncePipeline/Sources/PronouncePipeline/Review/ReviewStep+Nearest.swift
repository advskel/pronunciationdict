import PronounceKit

/// The names from around the world, asked for the nearest an American can come to them
/// (REQ-REV-17, D-476).
extension ReviewStep {
    /// The entries of a spelling without the names from around the world, which a round of their
    /// own adds; a spelling that has nothing else is asked about as it is.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: Those to ask about first, and the names, each in the same order.
    internal func split(_ entries: [Entry]) -> (own: [Entry], added: [Entry]) {
        let added = entries.filter(inputs.worldNames.contains)
        return added.count == entries.count
            ? (entries, []) : (entries.filter { !inputs.worldNames.contains($0) }, added)
    }

    /// The first round of a spelling: another question for one that only a name from around the
    /// world has (REQ-REV-17).
    ///
    /// - Parameters:
    ///   - entries: The spelling's entries.
    ///   - key: Its search key.
    /// - Returns: The round.
    internal func firstRound(of entries: [Entry], key: String) -> ReviewRound {
        let isWorld = inputs.worldNames.contains(key: key)
        return isWorld && entries.count == 1 && isAskedForNearest(entries[0], key: key)
            ? .world : .first
    }

    /// Whether an entry is a name whose American form is to be the nearest an American can come
    /// (REQ-REV-17): only the AI gives that form, and the name is one of `world-names` or has a
    /// native sound from a source.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - key: Its search key.
    /// - Returns: True when it is.
    private func isAskedForNearest(_ entry: Entry, key: String) -> Bool {
        let isGenerated = { (sources: [SourceCode]) in sources == [PipelineConstants.generated] }
        return entry.isNameFromAIAlone
            && (inputs.worldNames.contains(key: key)
                || entry.pronunciations.contains { form in
                    !form.language.isAmericanEnglish && !form.ipa.isEmpty
                        && !isGenerated(form.sources)
                })
    }

    /// The names from around the world among a spelling's meanings, each asked by itself for the
    /// nearest an American can come to it, once nothing else of the spelling waits (REQ-REV-17,
    /// D-476).
    ///
    /// - Parameters:
    ///   - entries: The spelling's entries.
    ///   - key: Its search key.
    ///   - outcome: What to count and list in.
    /// - Returns: The entries.
    internal func nearest(in entries: [Entry], key: String, outcome: inout ReviewOutcome) -> [Entry]
    {
        var names: [Int: ReviewSpelling] = [:]
        for index in entries.indices where entries[index].isNameFromAIAlone {
            let alone = spelling(key: key, entries: [entries[index]], round: .nearest)
            // An answer stays when a later import takes back the native sound that led to it.
            if isAskedForNearest(entries[index], key: key) || inputs.answers.covers(alone.question)
            {
                names[index] = alone
            }
        }
        guard !names.isEmpty else {
            return entries
        }
        let whole = spelling(key: key, entries: entries, round: .first)
        var doubts: [SettledDoubt] = []
        for index in whole.cards.shown {
            guard let alone = names[index] else {
                continue
            }
            if !inputs.answers.covers(alone.question) {
                Self.ask(about: alone, in: &outcome)
            } else if let answer = inputs.answers.answer(to: alone.question) {
                let isOlder = !inputs.worldNames.contains(entries[index])
                let isAmerican = facts.names.ranks(of: entries[index].spelling) != nil
                doubts += settled(alone.heard(by: answer), of: alone, outcome: &outcome)
                    .map { $0.moved(to: whole.group.places[index]) }
                    .map { isOlder ? $0.keepingBoth(isAmerican: isAmerican) : $0 }
            }
        }
        return doubts.isEmpty
            ? entries : make([], settling: doubts, in: whole, outcome: &outcome).entries
    }
    /// The entries with each name from around the world behind the people who bear it, where a
    /// source says how one of them is said and only the AI, and otherwise, how the name is
    /// (REQ-REV-17, D-484): *Kevon* is KEE-von, as three athletes say it, before the AI's KEV-in.
    ///
    /// - Parameter entries: The spelling's entries, as the review leaves them.
    /// - Returns: The entries, the others in the same order.
    internal func behindPersons(_ entries: [Entry]) -> [Entry] {
        var ordered = entries
        for name in entries where inputs.worldNames.contains(name) {
            guard let own = name.firstSound, own.sources == [PipelineConstants.generated],
                let index = ordered.firstIndex(of: name),
                let last = ordered.lastIndex(where: { other in
                    guard other.kind == .person, let sound = other.firstSound else {
                        return false
                    }
                    return sound.sources != [PipelineConstants.generated] && !own.isSound(sound.ipa)
                }), index < last
            else {
                continue
            }
            ordered.remove(at: index)
            ordered.insert(name, at: last)
        }
        return ordered
    }
}
