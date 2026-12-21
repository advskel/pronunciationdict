import Foundation
import PronounceKit

/// The US natural features, parks, and counties that `gaps` reads from Wikidata: each named
/// without its generic words, with its label and state as its context, one for each search key,
/// the most Wikipedia editions first (D-389).
internal struct FeatureList: Equatable {
    /// One feature of the list.
    internal struct Feature: Equatable {
        /// The name without its generic words, as *Wakulla* or *Pend Oreille*.
        internal let name: String

        /// The context: the label and the state, as "Wakulla County, Florida"; the label alone
        /// for a feature in no state or several; empty when that is the name itself.
        internal let context: String

        /// How many Wikipedia editions have an article on it.
        internal let sitelinks: Int
    }

    /// What the rows of one item say: its label, its sitelinks, and the states it lies in.
    private struct Item {
        /// The English label.
        let label: String

        /// How many Wikipedia editions have an article on it.
        let sitelinks: Int

        /// The states it lies in.
        var states: Set<String>
    }

    /// The features, one for each search key of their names, the most sitelinks first; of two
    /// with as many, by name, then context, in code-point order (REQ-PIPE-2).
    internal let features: [Feature]

    /// Reads the query's answer (D-389).
    ///
    /// - Parameters:
    ///   - data: The answer's bytes, JSON.
    ///   - file: The answer's path, for errors.
    /// - Returns: The list.
    /// - Throws: `PipelineError.unreadableFile` when the answer is not the query's JSON.
    internal static func read(_ data: Data, file: String) throws(PipelineError) -> Self {
        // An item has a row for each state it lies in, and one with none when it names none.
        var items: [String: Item] = [:]
        for row in try WikidataRows.read(data, file: file).rows {
            var item = items[row.item] ?? Item(label: row.label, sitelinks: row.count, states: [])
            if let state = row.state {
                item.states.insert(state)
            }
            items[row.item] = item
        }
        var best: [String: Feature] = [:]
        for item in items.values {
            guard let name = LabelList.cleanedLabel(name(of: item.label), droppingEndings: [])
            else {
                continue
            }
            var context = item.label
            if item.states.count == 1, let state = item.states.first {
                context += PipelineConstants.regionSeparator + state
            }
            let feature = Feature(
                name: name, context: context == name ? "" : context, sitelinks: item.sitelinks)
            // D-389: one feature for each search key, the one with the most sitelinks.
            let key = SpellingKeys.searchKey(name)
            if let kept = best[key], !precedes(feature, kept) {
                continue
            }
            best[key] = feature
        }
        return Self(features: best.values.sorted(by: precedes))
    }

    /// A feature's label without its generic words: one at the end, then one at the start, each
    /// the longest that matches, unless nothing would be left (D-389).
    ///
    /// - Parameter label: Wikidata's English label.
    /// - Returns: The name, as *Wakulla* for "Wakulla County" or *Pend Oreille* for "Lake Pend
    ///   Oreille".
    internal static func name(of label: String) -> String {
        var name = label
        let trailing = PipelineConstants.featureTrailingWords.sorted { $0.count > $1.count }
        if let word = trailing.first(where: { name.lowercased().hasSuffix(" " + $0) }) {
            name = String(name.dropLast(word.count + 1))
        }
        let leading = PipelineConstants.featureLeadingWords.sorted { $0.count > $1.count }
        if let word = leading.first(where: { name.lowercased().hasPrefix($0 + " ") }) {
            name = String(name.dropFirst(word.count + 1))
        }
        return name.trimmingCharacters(in: .whitespaces)
    }

    /// Whether one feature comes before another: more sitelinks first, then the name, then the
    /// context, in code-point order.
    ///
    /// - Parameters:
    ///   - first: One feature.
    ///   - second: The other.
    /// - Returns: True when `first` comes first.
    private static func precedes(_ first: Feature, _ second: Feature) -> Bool {
        if first.sitelinks != second.sitelinks {
            return first.sitelinks > second.sitelinks
        }
        if first.name != second.name {
            return first.name.unicodeScalars.lexicographicallyPrecedes(second.name.unicodeScalars)
        }
        return first.context.unicodeScalars.lexicographicallyPrecedes(
            second.context.unicodeScalars)
    }
}
