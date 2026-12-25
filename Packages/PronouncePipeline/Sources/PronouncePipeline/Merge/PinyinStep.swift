import PronounceKit

/// Gives Chinese names the sounds of the pinyin table (REQ-MRG-14, D-485, D-487).
///
/// A name is Chinese when it has a Chinese form or `data/pinyin.tsv` lists it. The table's sound
/// takes the place of what only the AI gave and comes first, but after the override list's; the
/// sounds of dictionaries and guides stay behind it. Where the name is not mainly Chinese, since
/// most of its American bearers are not Asian (*Long*) or another language has it too (*Le*), its
/// own sounds stay first and the table's comes second, with a note.
internal struct PinyinStep {
    /// The entries to be taken as Chinese names.
    internal let list: ChineseNames

    /// The Census name lists, for the share of a last name's bearers who are Asian.
    internal let names: NameLists

    /// The drop list's rows for these names, applied to the finished entries (D-487).
    internal private(set) var drops: LateDrops

    /// What the step did.
    internal private(set) var counts = PinyinCounts()

    /// Makes a step.
    ///
    /// - Parameters:
    ///   - list: The entries to be taken as Chinese names.
    ///   - names: The Census name lists.
    ///   - drops: The drop list's rows for these names.
    internal init(list: ChineseNames, names: NameLists, drops: LateDrops) {
        self.list = list
        self.names = names
        self.drops = drops
    }

    /// The table's sound of an entry.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The pronunciation, or nil when the spelling is not pinyin or has not as many
    ///   syllables as the name has characters.
    /// - Throws: `EntryError`, which the table's sound never gives.
    private static func sound(of entry: Entry) throws(EntryError) -> Pronunciation? {
        let characters = entry.pronunciations
            .filter { $0.language.code == PipelineConstants.chineseLanguage }
            .compactMap { $0.written?.text.count }
            .max()
        let source = PipelineConstants.pinyin
        guard
            let sound = PinyinReading(
                entry.spelling, characters: characters, near: entry.firstSound?.americanIPA
            )?.sound
        else {
            return nil
        }
        return try Pronunciation(
            ipa: sound.text,
            language: .americanEnglish,
            label: .also,
            sources: [source],
            confidence: PipelineConstants.sourceProfiles[source]?.confidence ?? 0
        )
    }

    /// Whether two pronunciations are one sound (REQ-MRG-2).
    ///
    /// - Parameters:
    ///   - first: One.
    ///   - second: The other.
    /// - Returns: True when they are, and both are American.
    private static func isSame(_ first: Pronunciation, _ second: Pronunciation) -> Bool {
        guard let one = first.americanIPA, let other = second.americanIPA else {
            return false
        }
        return one.isSameSound(as: other)
    }

    /// Whether only the AI answers give a pronunciation.
    ///
    /// - Parameter sound: The pronunciation.
    /// - Returns: True when they do.
    private static func isAnswer(_ sound: Pronunciation) -> Bool {
        sound.sources == [PipelineConstants.generated]
    }

    /// Whether an entry keeps its own sound before the table's (D-487): it is not listed, and most
    /// of its American bearers are not Asian or another language has the name too.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: True when it does.
    private func isMainlyOther(_ entry: Entry) -> Bool {
        guard list.line(of: entry) == nil else {
            return false
        }
        let share = names.ranks(of: entry.spelling)?.asianShare
        return share.map { $0 < PipelineConstants.chineseNameShare } == true
            || entry.pronunciations.contains { sound in
                !sound.language.isAmericanEnglish
                    && sound.language.code != PipelineConstants.chineseLanguage
            }
    }

    /// Puts the table's sounds into entries.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The entries, in the same order, without one that the drop list left no sound.
    /// - Throws: `PipelineError.invalidRecord` for a row of either list that names no entry, one
    ///   that is not pinyin, or a sound that is not there, and `.mergeFailed` for an entry that
    ///   breaks a rule.
    internal mutating func apply(to entries: [Entry]) throws(PipelineError) -> [Entry] {
        var said: [Entry] = []
        said.reserveCapacity(entries.count)
        var found: Set<Int> = []
        for entry in entries {
            let line = list.line(of: entry)
            let isChinese =
                entry.kind == .name
                && entry.pronunciations.contains { sound in
                    sound.language.code == PipelineConstants.chineseLanguage
                }
            let kept = try drops.kept(of: entry)
            do {
                if line != nil || isChinese, let sound = try Self.sound(of: entry) {
                    found.formUnion(line.map { [$0] } ?? [])
                    said.append(try with(sound, in: entry, keeping: kept))
                    continue
                }
                counts.unread += isChinese ? 1 : 0
                if kept.count == entry.pronunciations.count {
                    said.append(entry)
                } else if kept.contains(where: \.language.isAmericanEnglish) {
                    said.append(try entry.with(pronunciations: try Entry.relabeled(kept)))
                }
            } catch {
                throw .mergeFailed(spelling: entry.spelling, reason: "\(error)")
            }
        }
        if let line = list.firstLine(notIn: found) {
            throw .invalidRecord(
                file: list.file, line: line, reason: "no entry has this name, or it is not pinyin")
        }
        if let row = drops.firstUnused {
            throw .invalidRecord(
                file: PipelineConstants.dropListPath,
                line: row.line,
                reason: "no entry has this name"
            )
        }
        return said
    }

    /// An entry with the table's sound in its place.
    ///
    /// - Parameters:
    ///   - sound: The table's sound.
    ///   - entry: The entry.
    ///   - kept: The entry's pronunciations but those the drop list names.
    /// - Returns: The entry.
    /// - Throws: `EntryError` when it would break a rule of `04` §1.
    private mutating func with(
        _ sound: Pronunciation, in entry: Entry, keeping kept: [Pronunciation]
    ) throws(EntryError) -> Entry {
        let american = kept.filter(\.language.isAmericanEnglish)
        var own = american.filter { !Self.isSame($0, sound) }
        var joined = sound
        for same in american where Self.isSame(same, sound) {
            // The table's text stands, but the label and the note say whose the sound is.
            let label = same.label == .aiAnswer ? .also : same.label
            joined = try joined.with(label: label, note: joined.note ?? same.note)
                .joined(with: same)
        }
        let isOtherFirst =
            isMainlyOther(entry) && !(american.first.map { Self.isSame($0, sound) } ?? true)
        if isOtherFirst {
            counts.second += 1
            let note = joined.note ?? PipelineConstants.chineseNameNote
            own.insert(try joined.with(label: joined.label, note: note), at: 1)
        } else {
            counts.first += 1
            counts.replaced += own.count(where: Self.isAnswer)
            own.removeAll(where: Self.isAnswer)
            let checked = own.prefix { $0.sources.contains(.override) }.count
            own.insert(joined, at: checked)
        }
        let originals = kept.filter { !$0.language.isAmericanEnglish }
        return try entry.with(pronunciations: try Entry.relabeled(own + originals))
    }
}
