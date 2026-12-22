import Foundation
import PronounceKit

/// Makes an entry for each word that stands only inside entries of several words (REQ-MRG-12,
/// D-401).
///
/// A search for one word looks only at whole keys, so *Daario*, which the dictionary had only in
/// *Daario Naharis*, went to the small model.
internal struct InnerWords {
    /// One longer entry a word stands in.
    private struct Holder {
        /// The longer entry.
        let entry: Entry

        /// The word as it writes it.
        let word: String

        /// The word's part of its first pronunciation.
        let sound: AmericanIPA

        /// The longer entry's first American pronunciation.
        let whole: Pronunciation

        /// The rank of that pronunciation's best source (P-SRC).
        let rank: Int
    }

    /// The name lists.
    internal let names: NameLists

    /// What the list of an AI answer says of it, by merge key: a word of a brand's name is a
    /// brand's too (REQ-CAT-1).
    internal let lists: [ExactText: ListCategory]

    /// The words of a spelling, split at spaces, without the punctuation at their ends.
    ///
    /// - Parameter spelling: The spelling.
    /// - Returns: The words, each as written.
    private static func words(of spelling: String) -> [String] {
        spelling.split(whereSeparator: \.isWhitespace)
            .map { String($0).trimmingCharacters(in: .punctuationCharacters) }
    }

    /// The words of an entry of several words, each with its part of the entry's first
    /// pronunciation; none when the two do not have as many words.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The words made of letters and apostrophes that have a sound of their own.
    private static func holders(in entry: Entry) -> [Holder] {
        let words = words(of: entry.spelling)
        guard words.count > 1,
            let whole = entry.pronunciations.first(where: \.language.isAmericanEnglish),
            let ipa = whole.americanIPA, ipa.syllableCounts.count == words.count
        else {
            return []
        }
        let rank = whole.sources.compactMap { PipelineConstants.sourceProfiles[$0]?.rank }.min()
        return words.enumerated().compactMap { index, word in
            guard word.allSatisfy({ $0.isLetter || SpellingKeys.isApostrophe($0) }),
                let sound = ipa.word(at: index)
            else {
                return nil
            }
            return Holder(
                entry: entry, word: word, sound: sound, whole: whole, rank: rank ?? Int.max)
        }
    }

    /// The word's kind and context, from the longer entry's: a `name` for a name or a person;
    /// for an AI answer its list's kind, else a `word` for a word or a topic; and otherwise the
    /// longer entry's kind, with the series of a `fiction` entry and no other context.
    ///
    /// - Parameter entry: The longer entry.
    /// - Returns: The kind and the context.
    private func kind(from entry: Entry) -> (kind: EntryKind, context: String) {
        switch entry.kind {
        case .name, .person:
            (.name, "")

        case .word, .topic:
            (listKind(of: entry) ?? .word, "")

        case .fiction:
            (.fiction, entry.context)

        default:
            (entry.kind, "")
        }
    }

    /// The kind the list of an AI-only `word` gives it.
    ///
    /// - Parameter entry: The entry.
    /// - Returns: The kind, or nil.
    private func listKind(of entry: Entry) -> EntryKind? {
        entry.kind == .word && entry.isGeneratedOnly
            ? lists[ExactText(SpellingKeys.mergeKey(entry.spelling))]?.kind : nil
    }

    /// The new entries.
    ///
    /// - Parameter entries: Every entry, in `sort` order.
    /// - Returns: The drafts of the words no entry has, in key order.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    internal func drafts(from entries: [Entry]) throws(PipelineError) -> [EntryDraft] {
        var known: Set<String> = []
        for entry in entries {
            known.formUnion(EntryKey.keys(of: entry).map(\.key))
        }
        var holders: [String: [Holder]] = [:]
        for entry in entries {
            for holder in Self.holders(in: entry) {
                let key = SpellingKeys.searchKey(holder.word)
                if key.count >= PipelineConstants.shortestInnerWord, !known.contains(key) {
                    holders[key, default: []].append(holder)
                }
            }
        }
        var drafts: [EntryDraft] = []
        for (_, group) in holders.sorted(by: { $0.key.precedesInCodePoints($1.key) }) {
            drafts.append(try draft(of: group))
        }
        return drafts
    }

    /// The entry of a word: its sounds in every longer entry, joined as any entry's are, with
    /// the kind and the detail of the one whose source ranks highest, the first in `sort` order
    /// of those.
    ///
    /// - Parameter holders: The longer entries it stands in, in `sort` order, at least one.
    /// - Returns: The draft.
    /// - Throws: `PipelineError.mergeFailed` for an entry that breaks a rule.
    private func draft(of holders: [Holder]) throws(PipelineError) -> EntryDraft {
        let main = holders.min { $0.rank < $1.rank } ?? holders[0]
        let (kind, context) = kind(from: main.entry)
        var units: [MergeUnit] = []
        for holder in holders {
            let isMain = ExactText(holder.entry.spelling) == ExactText(main.entry.spelling)
            for source in holder.whole.sources {
                guard let profile = PipelineConstants.sourceProfiles[source] else {
                    continue
                }
                units.append(
                    MergeUnit(
                        source: source,
                        // P-CONF-5: a part's pronunciation is less certain than the whole's.
                        profile: SourceProfile(
                            rank: profile.rank,
                            family: profile.family,
                            isCaseAware: profile.isCaseAware,
                            confidence: profile.confidence * WordForms.compositionConfidence
                        ),
                        spelling: holder.word,
                        detail: isMain
                            ? PipelineConstants.innerWordDetail + main.entry.spelling : nil,
                        reference: holder.whole.references.first { $0.source == source }?.text,
                        pronunciation: RecordPronunciation(ipa: holder.sound.text),
                        identity: .american(holder.sound)
                    ))
            }
        }
        let entryID = EntryID(
            mergeKey: SpellingKeys.mergeKey(main.word), kind: kind, context: context)
        return try EntryDraft(entryID: entryID, units: units, names: names)
    }
}
