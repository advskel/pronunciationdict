import PronounceKit
import PronounceStore

@testable import PronounceFlow

/// A stand-in dictionary made from a short list of entries, whose lookups the tests of names and
/// phrases read: each entry is a kind, a spelling, and one American sound from some sources.
internal struct StandInDictionary: Sendable {
    /// One entry of the stand-in dictionary.
    internal struct Item: Sendable {
        /// The source of an entry that is not told of another: CMUdict.
        internal static let usualSource = "cmudict"

        /// Its kind.
        internal let kind: EntryKind

        /// Its spelling.
        internal let spelling: String

        /// Its American sound, as the dictionary stores it.
        internal let sound: String

        /// The codes of the sources that give the sound.
        internal let sources: [String]

        /// Its context.
        internal let context: String

        /// Makes an entry that CMUdict gives, with no context.
        ///
        /// - Parameters:
        ///   - kind: Its kind.
        ///   - spelling: Its spelling.
        ///   - sound: Its sound.
        internal init(_ kind: EntryKind, _ spelling: String, _ sound: String) {
            self.init(kind, spelling, sound, by: [Self.usualSource], in: "")
        }

        /// Makes an entry with no context.
        ///
        /// - Parameters:
        ///   - kind: Its kind.
        ///   - spelling: Its spelling.
        ///   - sound: Its sound.
        ///   - sources: The sources that give it.
        internal init(_ kind: EntryKind, _ spelling: String, _ sound: String, by sources: [String])
        {
            self.init(kind, spelling, sound, by: sources, in: "")
        }

        /// Makes an entry that CMUdict gives.
        ///
        /// - Parameters:
        ///   - kind: Its kind.
        ///   - spelling: Its spelling.
        ///   - sound: Its sound.
        ///   - context: Its context.
        internal init(_ kind: EntryKind, _ spelling: String, _ sound: String, in context: String) {
            self.init(kind, spelling, sound, by: [Self.usualSource], in: context)
        }

        /// Makes an entry.
        ///
        /// - Parameters:
        ///   - kind: Its kind.
        ///   - spelling: Its spelling.
        ///   - sound: Its sound.
        ///   - sources: The sources that give it.
        ///   - context: Its context.
        internal init(
            _ kind: EntryKind,
            _ spelling: String,
            _ sound: String,
            by sources: [String],
            in context: String
        ) {
            self.kind = kind
            self.spelling = spelling
            self.sound = sound
            self.sources = sources
            self.context = context
        }

        /// The entry.
        ///
        /// - Returns: The entry.
        /// - Throws: `EntryError` for a broken rule.
        internal func entry() throws -> Entry {
            let sounds = [try TestEntries.american(sound, sources)]
            guard !context.isEmpty else {
                return try TestEntries.entry(spelling, kind, sounds)
            }
            return try TestEntries.entry(spelling, kind, sounds, context: context, detail: nil)
        }
    }

    /// The popularity of a key the stand-in dictionary is not told of.
    internal static let usualPopularity = 64

    /// The entries, in the order the reader gives those of one key.
    private let items: [Item]

    /// The popularity of a key, by key.
    private let popularities: [String: Int]

    /// The entries the full-text read gives, whatever the query.
    private let matches: [Item]

    /// Makes a stand-in dictionary of keys that are all as popular as the usual.
    ///
    /// - Parameter items: Its entries.
    internal init(_ items: [Item]) {
        self.init(items, popularity: [:], matches: [])
    }

    /// Makes a stand-in dictionary, some of whose keys are more popular than the usual.
    ///
    /// - Parameters:
    ///   - items: Its entries.
    ///   - popularity: How popular some keys are; any other is 64.
    internal init(_ items: [Item], popularity: [String: Int]) {
        self.init(items, popularity: popularity, matches: [])
    }

    /// Makes a stand-in dictionary whose full-text read gives some entries.
    ///
    /// - Parameters:
    ///   - items: Its entries.
    ///   - matches: The entries every full-text read gives.
    internal init(_ items: [Item], matches: [Item]) {
        self.init(items, popularity: [:], matches: matches)
    }

    /// Makes a stand-in dictionary.
    ///
    /// - Parameters:
    ///   - items: Its entries.
    ///   - popularity: How popular some keys are; any other is 64.
    ///   - matches: The entries every full-text read gives.
    internal init(_ items: [Item], popularity: [String: Int], matches: [Item]) {
        self.items = items
        self.popularities = popularity
        self.matches = matches
    }

    /// The reader of the stand-in dictionary.
    ///
    /// - Returns: The reader.
    /// - Throws: `EntryError` for a broken rule.
    internal func reader() throws -> StubReader {
        var entries: [String: [Entry]] = [:]
        for item in items {
            entries[SpellingKeys.searchKey(item.spelling), default: []].append(try item.entry())
        }
        let keys = entries.keys.sorted().map { key in
            SearchKeyRow(
                key: key,
                popularity: popularities[key] ?? Self.usualPopularity,
                display: entries[key]?.first?.spelling ?? key,
                isListed: true)
        }
        return StubReader(
            entries, error: nil, keys: keys, fullText: try matches.map { try $0.entry() })
    }

    /// What the lookup gives for a query, which it corrects when it can.
    ///
    /// - Parameter query: The query.
    /// - Returns: The outcome.
    /// - Throws: An error of the stand-in.
    internal func outcome(_ query: String) async throws -> LookupOutcome {
        try await outcome(query, correcting: true, turnedDown: [])
    }

    /// What the lookup gives for a query, with no text turned down.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - correcting: False after "Search instead".
    /// - Returns: The outcome.
    /// - Throws: An error of the stand-in.
    internal func outcome(_ query: String, correcting: Bool) async throws -> LookupOutcome {
        try await outcome(query, correcting: correcting, turnedDown: [])
    }

    /// What the lookup gives for a query, which it corrects when it can.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - turnedDown: The texts left out of "Did you mean".
    /// - Returns: The outcome.
    /// - Throws: An error of the stand-in.
    internal func outcome(_ query: String, turnedDown: Set<String>) async throws -> LookupOutcome {
        try await outcome(query, correcting: true, turnedDown: turnedDown)
    }

    /// What the lookup gives for a query.
    ///
    /// - Parameters:
    ///   - query: The query.
    ///   - correcting: False after "Search instead".
    ///   - turnedDown: The texts left out of "Did you mean".
    /// - Returns: The outcome.
    /// - Throws: An error of the stand-in.
    internal func outcome(
        _ query: String,
        correcting: Bool,
        turnedDown: Set<String>
    ) async throws -> LookupOutcome {
        let reader = try reader()
        let keyList = KeyListLoader()
        await keyList.start(reading: reader)
        return try await Lookup(reader: reader, keyList: keyList).outcome(
            for: query, correcting: correcting, turnedDown: turnedDown)
    }

    /// The first sound the lookup gives for a query.
    ///
    /// - Parameter query: The query.
    /// - Returns: Its IPA, or nil without an entry.
    /// - Throws: An error of the stand-in.
    internal func sound(_ query: String) async throws -> String? {
        try await outcome(query).entries.first?.pronunciations.first?.ipa
    }
}
