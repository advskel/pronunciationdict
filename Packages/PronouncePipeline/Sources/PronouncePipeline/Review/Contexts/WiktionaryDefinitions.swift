import Foundation

/// The definitions of Wiktionary's English entries, read once from the extract (REQ-REV-8,
/// REQ-REV-13): all of those of the words asked about, and the first few of every other word,
/// which "alternative form of" may lead to.
internal struct WiktionaryDefinitions {
    /// One definition.
    internal struct Definition: Hashable, Sendable {
        /// The part of speech, as Wiktionary names it.
        internal let part: String

        /// The definition, with that of the word it leads to, if it is only a form of one.
        internal let gloss: String

        /// The headword whose page says it.
        internal let word: String
    }

    /// One sense, as it is kept while the extract is read.
    private struct Sense {
        /// The definition.
        let gloss: String

        /// The word it says this one is a form of, if any.
        let base: String?
    }

    /// One entry: a word of one etymology and part of speech.
    private struct Section {
        /// The part of speech.
        let part: String

        /// Its senses.
        let senses: [Sense]
    }

    /// The words asked about.
    private let wanted: Set<String>

    /// The entries of those words, in the file's order.
    private var sections: [String: [Section]] = [:]

    /// The first definitions of every other word, by its part of speech.
    private var others: [String: [String: [String]]] = [:]

    /// Reads JSON.
    private let decoder = JSONDecoder()

    /// Prepares to read the entries of some words.
    ///
    /// - Parameter words: The words, as spelled.
    internal init(of words: Set<String>) {
        wanted = words
    }

    /// Reads the extract.
    ///
    /// - Parameters:
    ///   - words: The words asked about, as spelled.
    ///   - url: The extract.
    ///   - path: Its path from the repository's folder, for errors.
    /// - Returns: The definitions.
    /// - Throws: `PipelineError.unreadableFile` when the extract cannot be read.
    internal static func read(of words: Set<String>, from url: URL, path: String)
        throws(PipelineError) -> Self
    {
        var definitions = Self(of: words)
        try GzipLineStream(url: url, path: path).forEachLine { line in
            definitions.read(line)
        }
        return definitions
    }

    /// Reads one line of the extract; one that is no English entry is passed over.
    ///
    /// - Parameter line: The line.
    internal mutating func read(_ line: Data) {
        guard let word = WiktionaryImporter.englishHeadword(in: line),
            let entry = try? decoder.decode(WiktionaryDefinedEntry.self, from: line)
        else {
            return
        }
        let current = entry.senses.filter { !$0.isOld } + entry.senses.filter(\.isOld)
        let senses = current.compactMap { sense -> Sense? in
            let gloss = EvidencePiece.cut(
                sense.gloss, to: PipelineConstants.definitionLength)
            return gloss.isEmpty ? nil : Sense(gloss: gloss, base: sense.base)
        }
        if wanted.contains(word) {
            sections[word, default: []].append(Section(part: entry.part, senses: senses))
        } else {
            let own = senses.filter { $0.base == nil }.map(\.gloss)
            let known = others[word]?[entry.part] ?? []
            let left = PipelineConstants.definitionsFollowed - known.count
            if left > 0, !own.isEmpty {
                others[word, default: [:]][entry.part] = known + own.prefix(left)
            }
        }
    }

    /// The definitions of a word: the first of each of its entries, then the second of each, and
    /// so on, so that no origin is hidden behind another's many senses.
    ///
    /// - Parameter word: The word, as spelled.
    /// - Returns: The definitions, none for a word Wiktionary does not have.
    internal func definitions(of word: String) -> [Definition] {
        let own = sections[word] ?? []
        var found: [Definition] = []
        var place = 0
        while own.contains(where: { $0.senses.count > place }) {
            for section in own where section.senses.count > place {
                let sense = section.senses[place]
                // REQ-REV-8: "alternative form of" is followed once.
                let meant = sense.base.map { glosses(of: $0, as: section.part) } ?? []
                if let base = sense.base, !meant.isEmpty {
                    found += meant.map { gloss in
                        Definition(
                            part: section.part, gloss: "form of \(base): \(gloss)", word: base)
                    }
                } else {
                    found.append(Definition(part: section.part, gloss: sense.gloss, word: word))
                }
            }
            place += 1
        }
        var seen: Set<Definition> = []
        return found.filter { seen.insert($0).inserted }
    }

    /// The first definitions of a word as one part of speech that are its own.
    ///
    /// - Parameters:
    ///   - word: The word.
    ///   - part: The part of speech.
    /// - Returns: The definitions; none when the word is not used so.
    private func glosses(of word: String, as part: String) -> [String] {
        guard let own = sections[word] else {
            return others[word]?[part] ?? []
        }
        let senses = own.filter { $0.part == part }
            .flatMap(\.senses)
            .filter { $0.base == nil }
        return senses.prefix(PipelineConstants.definitionsFollowed).map(\.gloss)
    }
}
