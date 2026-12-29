import Foundation
import PronounceKit

/// One search key of an entry, and whether it came from the spelling or the context
/// (REQ-IDX-1, REQ-IDX-4).
internal struct EntryKey: Sendable, Hashable {
    /// The names of the states, the longest first, so that *West Virginia* does not name *Virginia*
    /// too.
    private static let states = PipelineConstants.postalAbbreviations.keys.sorted { first, second in
        first.count != second.count
            ? first.count > second.count : first.precedesInCodePoints(second)
    }

    /// What a description calls the United States.
    private static let countryPattern = "United States|\\bU\\.S\\.|\\bUSA?\\b"

    /// The key.
    internal let key: String

    /// Whether it came from the spelling; false for the context and the place alias.
    internal let isFromSpelling: Bool

    /// The text that a suggestion for the key shows: the spelling, the context, or a place with the
    /// state that its description names.
    internal let text: String

    /// Whether it is only another way to type the place, which stays out of the key list in memory
    /// (REQ-IDX-5, D-518, D-521).
    internal var isAlias = false

    /// The keys of an entry, each once, empty ones left out (REQ-IDX-1, REQ-KEY-2).
    ///
    /// The search key and alternate key of the spelling; for an entry with a context the search
    /// key of the context, except a `fiction` entry's, which is only its series (D-395); for a
    /// US place also the key with its postal abbreviation (P-KEY-4, D-114).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: Its keys; a key from both the spelling and the context counts as the
    ///   spelling's.
    internal static func keys(of entry: Entry) -> [Self] {
        var fromSpelling = [SpellingKeys.searchKey(entry.spelling)]
        if let alternate = SpellingKeys.alternateKey(entry.spelling) {
            fromSpelling.append(alternate)
        }
        var fromContext: [String] = []
        if !entry.isPlain {
            fromContext.append(SpellingKeys.searchKey(entry.context))
        }
        if entry.kind == .place, let alias = placeAlias(of: entry.context) {
            fromContext.append(alias)
        }
        var keys: [Self] = []
        let all =
            fromSpelling.map { (text: $0, spelled: true) }
            + fromContext.map { (text: $0, spelled: false) }
        for candidate in all
        where !candidate.text.isEmpty && !keys.contains(where: { $0.key == candidate.text }) {
            keys.append(
                Self(
                    key: candidate.text,
                    isFromSpelling: candidate.spelled,
                    text: candidate.spelled ? entry.spelling : entry.context
                ))
        }
        return keys
    }

    /// Every search key that an entry made of a record may have, and perhaps one more (REQ-IDX-1).
    ///
    /// - Parameter record: The record.
    /// - Returns: The keys.
    internal static func texts(of record: Record) -> Set<String> {
        var found: Set<String> = []
        for own in [record.spelling, record.context] where !own.isEmpty {
            found.insert(SpellingKeys.searchKey(own))
            found.formUnion([SpellingKeys.alternateKey(own)].compactMap(\.self))
        }
        guard record.kind == .place else {
            return found
        }
        var places = [record.spelling, record.context]
        if !record.context.contains(PipelineConstants.regionSeparator),
            let named = record.detail.flatMap(state(namedIn:))
        {
            places.append(record.spelling + PipelineConstants.regionSeparator + named)
        }
        for place in places {
            var written = [place]
            if place.hasPrefix(PipelineConstants.fort) {
                written.append(
                    PipelineConstants.shortFort + place.dropFirst(PipelineConstants.fort.count))
            }
            for full in written {
                found.insert(SpellingKeys.searchKey(full))
                found.formUnion([placeAlias(of: full)].compactMap(\.self))
            }
        }
        return found
    }

    /// The key of a US place with its state's postal abbreviation, so "peabody ma" finds
    /// Peabody, Massachusetts (REQ-IDX-1, P-KEY-4, D-114).
    ///
    /// - Parameter context: A place's context.
    /// - Returns: The key, or nil when the context does not end in ", " and a state's name.
    internal static func placeAlias(of context: String) -> String? {
        guard let range = context.range(of: PipelineConstants.regionSeparator, options: .backwards),
            let code = PipelineConstants.postalAbbreviations[String(context[range.upperBound...])]
        else {
            return nil
        }
        return SpellingKeys.searchKey(String(context[..<range.lowerBound]) + code)
    }

    /// The keys of a US place whose context has no state, but whose description names one: "boston
    /// massachusetts" and "boston ma" (REQ-IDX-1, D-518).
    ///
    /// The context is empty, or it is the title of an article that needs no state, such as
    /// "Denver". An abbreviation gets none: the *CA* of California with its state is "caca".
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - towns: The US places of the Census list, by "<Name>, <State>", which tell the towns of
    ///     the state of Georgia from those of the country.
    /// - Returns: The two keys, or none.
    internal static func stateKeys(of entry: Entry, towns: [ExactText: Int]) -> [Self] {
        let isAbbreviation =
            entry.spelling.last.map(SpellingKeys.isPeriod) == true
            || !entry.spelling.contains(where: \.isLowercase)
        guard entry.kind == .place, !isAbbreviation, entry.tellingContext.isEmpty,
            let detail = entry.detail, let state = state(namedIn: detail)
        else {
            return []
        }
        let place = entry.spelling + PipelineConstants.regionSeparator + state
        guard
            state != PipelineConstants.stateAndCountry || towns[ExactText(place)] != nil
                || detail.range(of: countryPattern, options: .regularExpression) != nil
        else {
            return []
        }
        let written = [SpellingKeys.searchKey(place), placeAlias(of: place)].compactMap(\.self)
        return written.map { Self(key: $0, isFromSpelling: false, text: place, isAlias: true) }
    }

    /// The keys of a place named *Fort*, typed short: "ft worth" and "ft worth tx" (REQ-IDX-1,
    /// D-521).
    ///
    /// - Parameter entry: The entry.
    /// - Returns: One for each of its texts that begins so.
    internal static func fortKeys(of entry: Entry) -> [Self] {
        guard entry.kind == .place else {
            return []
        }
        var keys: [Self] = []
        for full in [entry.spelling, entry.context] where full.hasPrefix(PipelineConstants.fort) {
            let short = PipelineConstants.shortFort + full.dropFirst(PipelineConstants.fort.count)
            let written = [SpellingKeys.searchKey(short), placeAlias(of: short)].compactMap(\.self)
            for typed in written where !keys.contains(where: { $0.key == typed }) {
                keys.append(Self(key: typed, isFromSpelling: false, text: full, isAlias: true))
            }
        }
        return keys
    }

    /// The only state that a description names.
    ///
    /// - Parameter detail: The description.
    /// - Returns: The state; nil for one that names several, that names Washington, D.C., or Baja
    ///   California, or that begins with the state, whose own name the entry then is.
    private static func state(namedIn detail: String) -> String? {
        var rest = detail
        for other in PipelineConstants.placesNamedAsStates {
            rest = rest.replacing(other, with: "")
        }
        var named: Set<String> = []
        for state in states where rest.contains(state) {
            let pattern = "\\b\(state)\\b"
            guard rest.range(of: pattern, options: .regularExpression) != nil else {
                continue
            }
            named.insert(state)
            rest = rest.replacingOccurrences(of: pattern, with: "", options: .regularExpression)
        }
        return named.count == 1 ? named.first.flatMap { detail.hasPrefix($0) ? nil : $0 } : nil
    }
}
