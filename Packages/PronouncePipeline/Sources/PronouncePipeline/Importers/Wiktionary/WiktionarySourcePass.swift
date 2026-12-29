import Foundation
import PronounceKit

/// The Wiktionary importer's second pass: the entries of the source words the English entries
/// borrow from.
internal struct WiktionarySourcePass {
    /// Decodes the lines.
    internal let decoder = JSONDecoder()

    /// The source words looked for.
    internal let targets: Set<WiktionaryTarget>

    /// Their spellings, to skip a line without decoding it.
    internal let words: Set<String>

    /// The source words found.
    internal var found: [WiktionaryTarget: WiktionarySourceWord] = [:]

    /// Starts the pass.
    ///
    /// - Parameter targets: The source words looked for.
    internal init(targets: Set<WiktionaryTarget>) {
        self.targets = targets
        words = Set(targets.map(\.word))
    }

    /// Reads one line.
    ///
    /// - Parameter line: The line.
    internal mutating func read(_ line: Data) {
        guard line.containsBytes(WiktionaryImporter.ipaMarker),
            WiktionaryImporter.words(in: line).contains(where: words.contains),
            let entry = try? decoder.decode(WiktionaryEntry.self, from: line),
            let language = entry.langCode, language != WiktionaryTags.english
        else {
            return
        }
        let target = WiktionaryTarget(language: language, word: entry.word)
        guard targets.contains(target) else {
            return
        }
        var word = found[target] ?? WiktionarySourceWord(ipa: nil, romanizations: [])
        word.romanizations += entry.romanizations
        if language == JapaneseReading.language {
            word.readings += entry.sounds.compactMap(\.ipa)
        }
        if word.ipa == nil {
            let transcriptions = entry.sounds.compactMap(\.ipa)
            // D-149: the first between slashes, or the first between brackets.
            word.ipa =
                transcriptions.first(where: WiktionarySelection.isPhonemic)
                ?? transcriptions.first { $0.first == "[" && $0.last == "]" }
        }
        found[target] = word
    }
}
