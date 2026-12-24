import Foundation
import PronounceKit

/// One entry of the Wiktionary extract as REQ-GEN-1's `headwords` need it: its spelling, and
/// whether it is more than a form or a misspelling of another word (D-446).
internal struct WiktionaryHeadword: Decodable, Sendable {
    /// The key of the part of speech.
    private static let partKey = WiktionaryKey(stringValue: "pos")

    /// The key of the senses.
    private static let sensesKey = WiktionaryKey(stringValue: "senses")

    /// The key of the headword.
    private static let wordKey = WiktionaryKey(stringValue: "word")

    /// The headword as Wiktionary spells it.
    internal let spelling: String

    /// Whether the entry is a proper noun's.
    internal let isProperNoun: Bool

    /// Whether some sense says more than what form or misspelling of another word this is, and
    /// the entry is no affix, letter, or symbol.
    ///
    /// What an initialism or abbreviation stands for is such a sense (D-461).
    internal let isHeadword: Bool

    /// Whether the entry is an interjection and no sense of it is an initialism or abbreviation:
    /// *shh*, but not *BRB* (D-345, D-461).
    internal let isInterjection: Bool

    /// Decodes the fields read.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the word is missing or a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: WiktionaryKey.self)
        spelling = try container.decode(String.self, forKey: Self.wordKey)
        let part = try container.decodeIfPresent(String.self, forKey: Self.partKey) ?? ""
        isProperNoun = part == WiktionaryTags.properNoun
        var hasMeaning = false
        var isShortened = false
        if container.contains(Self.sensesKey) {
            var senses = try container.nestedUnkeyedContainer(forKey: Self.sensesKey)
            while !senses.isAtEnd {
                let sense = try senses.nestedContainer(keyedBy: WiktionaryKey.self)
                let tags = try sense.decodeIfPresent([String].self, forKey: .tags) ?? []
                let isShortening = Self.isShortening(tags)
                isShortened = isShortened || isShortening
                hasMeaning =
                    hasMeaning || isShortening
                    || PipelineConstants.formOnlyTags.isDisjoint(with: tags)
            }
        }
        isHeadword =
            hasMeaning && !WiktionaryTags.affixes.contains(part)
            && !PipelineConstants.headwordlessParts.contains(part)
        isInterjection = part == PipelineConstants.interjectionPart && !isShortened
    }

    /// Whether a sense says what an initialism, an acronym, or an abbreviation stands for (D-461).
    ///
    /// - Parameter tags: The sense's tags.
    /// - Returns: True for *MLB* or *yrs*, false for a clipping, an ellipsis, a contraction, a
    ///   misspelling, or a mere form.
    private static func isShortening(_ tags: [String]) -> Bool {
        !PipelineConstants.shorteningTags.isDisjoint(with: tags)
            && PipelineConstants.otherShorteningTags.isDisjoint(with: tags)
    }

    /// The entries of the extract that are headwords or interjections, for some search keys.
    ///
    /// - Parameters:
    ///   - stream: The extract.
    ///   - keys: The search keys asked for.
    /// - Returns: The entries by key, in the file's order.
    /// - Throws: `PipelineError.unreadableFile` when the extract cannot be read.
    internal static func read(_ stream: GzipLineStream, keys: Set<String>)
        throws(PipelineError) -> [String: [Self]]
    {
        let decoder = JSONDecoder()
        var found: [String: [Self]] = [:]
        try stream.forEachLine { line in
            guard let word = WiktionaryImporter.englishHeadword(in: line) else {
                return
            }
            // A word read without decoding may hold JSON's escapes; such a line is decoded.
            let key = SpellingKeys.searchKey(word)
            guard keys.contains(key) || word.contains("\\"),
                let entry = try? decoder.decode(Self.self, from: line),
                entry.isHeadword || entry.isInterjection
            else {
                return
            }
            let decodedKey = SpellingKeys.searchKey(entry.spelling)
            if keys.contains(decodedKey) {
                found[decodedKey, default: []].append(entry)
            }
        }
        return found
    }
}
