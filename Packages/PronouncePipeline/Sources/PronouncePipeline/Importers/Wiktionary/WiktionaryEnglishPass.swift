import Foundation
import PronounceKit

/// The Wiktionary importer's first pass: every English entry with a transcription or a borrowing
/// link.
internal struct WiktionaryEnglishPass {
    /// Decodes the lines.
    internal let decoder = JSONDecoder()

    /// The entries read, in the file's order.
    internal var readings: [WiktionaryReading] = []

    /// The rows rejected or skipped.
    internal var rejects: [RejectedRow] = []

    /// How many English entries were read that hold a transcription or a borrowing link; the
    /// others are skipped unread.
    internal var rowsRead = 0

    /// How many lines were read in all, for the log's locations.
    internal var lineNumber = 0

    /// The spellings Wiktionary gives as given names or surnames (D-144).
    internal var personalNames: Set<String> = []

    /// The merge keys of the English headwords in small letters, with or without a
    /// pronunciation: ordinary words (REQ-CAT-3).
    internal var ordinaryWords: Set<ExactText> = []

    /// The headwords that are only misspellings (REQ-MRG-17).
    private var misspellings = WiktionaryMisspellings()

    /// Reads one line.
    ///
    /// - Parameter line: The line.
    internal mutating func read(_ line: Data) {
        lineNumber += 1
        if let word = WiktionaryImporter.englishHeadword(in: line) {
            misspellings.read(word, line: line, decoder: decoder)
            if !SpellingForm.hasCapital(word) {
                ordinaryWords.insert(ExactText(SpellingKeys.mergeKey(word)))
            }
        }
        guard WiktionaryImporter.mentionsEnglish(line),
            line.containsBytes(WiktionaryImporter.ipaMarker)
                || line.containsBytes(WiktionaryImporter.borrowingMarker)
        else {
            return
        }
        guard let entry = try? decoder.decode(WiktionaryEntry.self, from: line) else {
            rejects.append(
                RejectedRow(location: "line \(lineNumber)", reason: .malformedRow, text: ""))
            return
        }
        guard entry.langCode == WiktionaryTags.english else {
            return
        }
        rowsRead += 1
        read(entry)
    }

    /// Reads one English entry.
    ///
    /// - Parameter entry: The entry.
    internal mutating func read(_ entry: WiktionaryEntry) {
        let partOfSpeech = entry.pos ?? ""
        let location = "\(entry.word) (\(partOfSpeech))"
        if WiktionaryTags.affixes.contains(partOfSpeech) {
            // D-142: an affix is part of a word, so it is skipped and counted.
            rejects.append(RejectedRow(location: location, reason: .affix, text: entry.word))
            return
        }
        let isProperNoun = partOfSpeech == WiktionaryTags.properNoun
        if isProperNoun, entry.senseCategories.contains(where: isPersonalName) {
            personalNames.insert(entry.word)
        }
        let chosen = WiktionarySelection.choose(entry, location: location)
        rejects += chosen.rejects
        var pronunciations: [(ipa: AmericanIPA, tags: [PronunciationTag])] = []
        var seen: Set<[String]> = []
        for sound in chosen.sounds where seen.insert([sound.ipa, sound.usage ?? ""]).inserted {
            pronunciations += read(sound, of: entry.word, at: location)
        }
        readings.append(
            WiktionaryReading(
                spelling: entry.word,
                kind: isProperNoun ? .name : .word,
                partOfSpeech: partOfSpeech,
                etymology: entry.etymologyNumber ?? WiktionaryTags.firstEtymology,
                pronunciations: pronunciations,
                link: WiktionaryLink.first(in: entry.etymologyTemplates)
            ))
    }

    /// Reads one chosen sound into American pronunciations, logging what is refused (D-141,
    /// D-200, D-218).
    ///
    /// - Parameters:
    ///   - sound: The sound.
    ///   - word: The entry's headword.
    ///   - location: Where it is, for the log.
    /// - Returns: Its readings, each with the tags the sound gives.
    private mutating func read(_ sound: WiktionaryChosenSound, of word: String, at location: String)
        -> [(ipa: AmericanIPA, tags: [PronunciationTag])]
    {
        let ipa = sound.ipa
        if let evidence = BritishTranscription.evidence(ipa, spelling: word) {
            // D-141, D-198: refused as another accent, and the evidence is logged.
            rejects.append(
                RejectedRow(
                    location: location, reason: .britishTranscription(evidence), text: ipa))
            return []
        }
        var tags = sound.tags.compactMap { WiktionaryTags.formTags[$0] }
        if let usage = sound.usage {
            // D-218: the note of a US-tagged sound is its usage.
            tags.append(.usage(usage))
        }
        let all: [AmericanIPA]
        do {
            all = try GeneralIPAReader.readings(of: ipa)
        } catch {
            rejects.append(RejectedRow(location: location, reason: .notation(error), text: ipa))
            return []
        }
        // D-200: a reading of only part of a phrase is rejected.
        let whole = all.filter { !WiktionaryPhrase.isPartial($0, of: word) }
        if whole.count < all.count {
            rejects.append(RejectedRow(location: location, reason: .partialPhrase, text: ipa))
        }
        return whole.map { ($0, tags) }
    }

    /// Whether a sense's category marks a given name or a surname (D-144).
    ///
    /// - Parameter category: The category, such as "English male given names".
    /// - Returns: True for a personal name's category.
    private func isPersonalName(_ category: String) -> Bool {
        WiktionaryTags.personalNameCategories.contains { category.contains($0) }
    }

    /// The source words that the first etymologies borrow from, under their language as
    /// written and under its part before the first hyphen (D-148).
    ///
    /// - Returns: The targets.
    internal func targets() -> Set<WiktionaryTarget> {
        var targets: Set<WiktionaryTarget> = []
        for reading in readings where reading.isFirstEtymology {
            guard let link = reading.link else {
                continue
            }
            targets.formUnion(WiktionaryTarget.lookups(of: link))
        }
        return targets
    }

    /// The entries read, by spelling and kind.
    ///
    /// - Returns: The spellings and kinds in the order they first appeared, and the entries of
    ///   each.
    private func grouped() -> (
        order: [CollectedKey], groups: [CollectedKey: [WiktionaryReading]]
    ) {
        var order: [CollectedKey] = []
        var groups: [CollectedKey: [WiktionaryReading]] = [:]
        for reading in readings {
            let key = CollectedKey(spelling: reading.spelling, kind: reading.kind)
            if groups[key] == nil {
                order.append(key)
            }
            groups[key, default: []].append(reading)
        }
        return (order, groups)
    }

    /// Makes the records from the entries read and the source words found (D-142, D-148
    /// to D-150).
    ///
    /// - Parameters:
    ///   - sources: The source words found, by language and word.
    ///   - names: What the sections of other languages give of names.
    /// - Returns: The import's result.
    internal func result(
        sources: [WiktionaryTarget: WiktionarySourceWord], names: WiktionaryNamesPass
    ) -> ImportResult {
        let (order, groups) = grouped()
        var collector = RecordCollector()
        var originalRejects: [RejectedRow] = []
        for key in order {
            let group = groups[key] ?? []
            let tags = WiktionaryPartsOfSpeech.tags(of: group)
            for reading in group {
                for pronunciation in reading.pronunciations {
                    collector.add(
                        pronunciation.ipa,
                        spelling: key.spelling,
                        kind: key.kind,
                        tags: (tags[pronunciation.ipa.text] ?? []) + pronunciation.tags
                    )
                }
            }
            let original = WiktionaryOriginal.find(for: key, in: group, sources: sources)
            switch original {
            case .found(let ipa, let language, let spelling):
                collector.addOriginal(
                    ipa,
                    language: language,
                    written: spelling,
                    spelling: key.spelling,
                    kind: key.kind
                )

            case .refused(let row):
                originalRejects.append(row)

            case .absent:
                break
            }
        }
        let made = collector.records()
        let native = names.records()
        return ImportResult(
            rowsRead: rowsRead,
            records: made.records,
            rejects: rejects + originalRejects + made.rejects + names.rejects + native.rejects,
            nullsSkipped: 0,
            flapsWithoutT: [],
            personalNames: personalNames,
            ordinaryWords: ordinaryWords,
            misspellings: misspellings.spellings,
            headwords: HeadwordMeanings(readings: readings),
            nativeNames: native.records,
            nameOrigins: names.origins,
            latinNames: names.latinNames,
            reconstructedNames: names.reconstructedNames
        )
    }
}
