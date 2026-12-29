import Foundation
import PronounceKit
import Synchronization

/// The names of the direct calls that nothing else in the dictionary touches, so that the merge can
/// take them in batches and give each what it would give it among all the others (D-494).
///
/// Such a name is one word with one search key, which no other record, no word of a longer entry,
/// and no row of a list has; the name lists do not rank it; and it has no Chinese form, by which
/// the table of pinyin says a name (REQ-MRG-14).
internal struct LoneNames: Sendable {
    /// The names of one file, by their search keys.
    private struct FileKeys: Sendable {
        /// Those that may be lone.
        var candidates: [String] = []

        /// Every key of the others.
        var others: [String] = []
    }

    /// No name is lone.
    internal static let nobody = Self(keys: [])

    /// The search keys of the names.
    private let keys: Set<String>

    /// Holds keys.
    ///
    /// - Parameter keys: The search keys.
    private init(keys: Set<String>) {
        self.keys = keys
    }

    /// Parts the names.
    ///
    /// - Parameters:
    ///   - names: The answers.
    ///   - taken: The keys that something else has, by `takenKeys(of:lists:evidence:)`.
    ///   - chinese: The keys that a record gives a Chinese form.
    ///   - lists: The name lists.
    /// - Throws: `PipelineError.missingInput`.
    internal init(
        of names: DirectNames, taken: Set<String>, chinese: Set<String>, lists: NameLists
    ) throws(PipelineError) {
        let files = names.files
        let results = Mutex<[Result<FileKeys, PipelineError>]>(
            Array(repeating: .success(FileKeys()), count: files.count))
        DispatchQueue.concurrentPerform(iterations: files.count) { index in
            let result = autoreleasepool {
                Result { () throws(PipelineError) in
                    Self.keys(of: try names.answered(in: files[index]), lists: lists)
                }
            }
            results.withLock { $0[index] = result }
        }
        var others = taken.union(chinese)
        var candidates: Set<String> = []
        for result in results.withLock(\.self) {
            let found = try result.get()
            others.formUnion(found.others)
            for key in found.candidates where !candidates.insert(key).inserted {
                // Two names share it.
                others.insert(key)
            }
        }
        keys = candidates.subtracting(others)
    }

    /// The keys of some names, parted by whether the name itself stands alone.
    ///
    /// - Parameters:
    ///   - names: The names, each with the language of its native form.
    ///   - lists: The name lists.
    /// - Returns: The keys.
    private static func keys(of names: [(name: String, language: String)], lists: NameLists)
        -> FileKeys
    {
        var found = FileKeys()
        for (name, language) in names {
            let key = SpellingKeys.searchKey(name)
            let alternate = SpellingKeys.alternateKey(name)
            let isChinese =
                LanguageTag(language)?.languageSubtag == PipelineConstants.chineseLanguage
            if alternate ?? key == key, !isChinese, lists.ranks(of: name) == nil,
                !TakenNames.words(of: name).contains(" ")
            {
                found.candidates.append(key)
            } else {
                found.others += [key] + (alternate.map { [$0] } ?? [])
            }
        }
        return found
    }

    /// The search keys that records other than those of the direct names give an entry, or that a
    /// longer entry has a word of (REQ-IDX-1, REQ-MRG-12).
    ///
    /// - Parameters:
    ///   - records: The records.
    ///   - people: The merge keys of the well-known people of the direct calls, whose words get no
    ///     entry (D-495).
    /// - Returns: The keys.
    internal static func takenKeys(of records: [SourcedRecord], people: Set<ExactText>)
        -> Set<String>
    {
        var taken: Set<String> = []
        for sourced in records where !sourced.isNativeForm {
            let record = sourced.record
            taken.formUnion(EntryKey.texts(of: record))
            let isPerson =
                record.kind == .person
                && people.contains(ExactText(SpellingKeys.mergeKey(record.spelling)))
            let words = record.spelling.split { $0.isWhitespace || SpellingKeys.isHyphen($0) }
            if words.count > 1, !isPerson {
                taken.formUnion(words.map { SpellingKeys.searchKey(String($0)) })
            }
        }
        return taken
    }

    /// Whether a name is one of them.
    ///
    /// - Parameter spelling: Its spelling.
    /// - Returns: True when it is.
    internal func contains(_ spelling: String) -> Bool {
        contains(key: SpellingKeys.searchKey(spelling))
    }

    /// Whether one of them has a search key.
    ///
    /// - Parameter key: The key.
    /// - Returns: True when one has.
    internal func contains(key: String) -> Bool { keys.contains(key) }
}
