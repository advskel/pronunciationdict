import PronounceKit

/// The candidates of one name for REQ-IMP-4: each word, each part of a word with hyphens or
/// dashes (D-165), each particle joined to the word after it (D-194), and a surname of several
/// words (D-176), with what the name needs to join chosen candidates back together.
internal struct NameCandidates {
    /// Sentence punctuation, which is not part of a word at its ends (R2-33): commas,
    /// semicolons, colons, question and exclamation marks, quotation marks, and brackets.
    private static let sentencePunctuation: Set<Character> = [
        ",", ";", ":", "!", "?", "\"", "\u{201C}", "\u{201D}", "\u{201E}", "\u{00AB}", "\u{00BB}",
        "(", ")", "[", "]", "{", "}",
    ]

    /// The whole name, its words without sentence punctuation at their ends, joined by spaces.
    internal let whole: String

    /// How many words the name has between spaces, as written (D-169).
    internal let wordCount: Int

    /// Every candidate, a word, part, or group once each.
    internal private(set) var candidates: [NameCandidate] = []

    /// The hyphen or dash written after each piece that a later piece of the same word follows.
    private let hyphenAfter: [Int: String]

    /// The first piece of each word.
    private let firstPieces: [Int]

    /// The last piece of each word.
    private let lastPieces: [Int]

    /// Reads a name into its candidates.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - surname: For Say How? and VOA, the surname as the source writes it before its comma
    ///     (D-176); nil otherwise.
    internal init(name: String, surname: String?) {
        let written = name.split(whereSeparator: \.isWhitespace).map(String.init)
        let words = written.map(Self.trimmed)
        wordCount = written.count
        whole = words.filter { !$0.isEmpty }.joined(separator: " ")
        let wordParts = words.map(Self.parts)
        var starts: [Int] = []
        var hyphens: [Int: String] = [:]
        var piece = 0
        for partsOfWord in wordParts {
            starts.append(piece)
            for (offset, part) in partsOfWord.enumerated() where !part.hyphen.isEmpty {
                hyphens[piece + offset] = part.hyphen
            }
            piece += max(partsOfWord.count, 1)
        }
        firstPieces = starts
        lastPieces = starts.indices.map { index in
            (index + 1 < starts.count ? starts[index + 1] : piece) - 1
        }
        hyphenAfter = hyphens
        let joins = Self.joins(of: words)
        addWords(words, parts: wordParts, joins: joins)
        for (index, next) in joins.sorted(by: { $0.key < $1.key }) {
            candidates.append(group(of: words, from: index, through: next, joinsParticle: true))
        }
        // D-176: a surname of several words is one candidate, in its place.
        if let range = Self.surnameRange(surname, in: written) {
            let joinsParticle = Self.isParticle(words[range.lowerBound])
            candidates.append(
                group(
                    of: words,
                    from: range.lowerBound,
                    through: range.upperBound,
                    joinsParticle: joinsParticle
                )
            )
        }
        var seen: Set<[Int]> = []
        candidates = candidates.filter { seen.insert([$0.start, $0.end]).inserted }
    }

    /// The word each particle joins (D-194): the next word that has a letter and is not a
    /// particle; a particle with no such word after it has nothing to join and stands as a word.
    ///
    /// - Parameter words: The name's words.
    /// - Returns: The place of the word joined, by the particle's place.
    private static func joins(of words: [String]) -> [Int: Int] {
        var joins: [Int: Int] = [:]
        for index in words.indices where isParticle(words[index]) {
            joins[index] = words.indices.dropFirst(index + 1).first { later in
                !isParticle(words[later]) && words[later].contains(where: \.isLetter)
            }
        }
        return joins
    }

    /// Where a surname of several words stands in the name (D-176).
    ///
    /// - Parameters:
    ///   - surname: The surname, if the source gives one.
    ///   - written: The name's words as written.
    /// - Returns: The places of its first and last words, or nil when it is one word or absent.
    private static func surnameRange(_ surname: String?, in written: [String]) -> ClosedRange<Int>?
    {
        guard let surnameWords = surname?.split(whereSeparator: \.isWhitespace).map(String.init),
            surnameWords.count > 1,
            let start = written.indices.first(where: { written[$0...].starts(with: surnameWords) })
        else {
            return nil
        }
        return start...(start + surnameWords.count - 1)
    }

    /// A word without sentence punctuation at its ends (R2-33).
    ///
    /// - Parameter word: The word as written.
    /// - Returns: The word, empty when it held only punctuation.
    private static func trimmed(_ word: String) -> String {
        var characters = Substring(word)
        while let first = characters.first, sentencePunctuation.contains(first) {
            characters.removeFirst()
        }
        while let last = characters.last, sentencePunctuation.contains(last) {
            characters.removeLast()
        }
        return String(characters)
    }

    /// Whether a word is a particle of P-NAME-1, compared by its search key.
    ///
    /// - Parameter word: The word.
    /// - Returns: True for a particle.
    private static func isParticle(_ word: String) -> Bool {
        PipelineConstants.particles.contains(SpellingKeys.searchKey(word))
    }

    /// The parts of a word between its hyphens or dashes, each with the hyphens written after it.
    ///
    /// - Parameter word: The word.
    /// - Returns: Its parts that hold text; one part, the word, when it has no hyphen.
    private static func parts(of word: String) -> [(text: String, hyphen: String)] {
        var parts: [(text: String, hyphen: String)] = []
        var text = ""
        var hyphen = ""
        for character in word {
            if PipelineConstants.nameHyphens.contains(character) {
                hyphen.append(character)
                continue
            }
            if !hyphen.isEmpty {
                if text.isEmpty {
                    hyphen = ""
                } else {
                    parts.append((text, hyphen))
                    text = ""
                    hyphen = ""
                }
            }
            text.append(character)
        }
        if !text.isEmpty {
            parts.append((text, ""))
        }
        return parts
    }

    /// Adds each word that has a letter, and each part of a hyphenated word, as a candidate.
    ///
    /// - Parameters:
    ///   - words: The name's words.
    ///   - parts: Each word's parts.
    ///   - joins: The word each particle joins, by the particle's place (D-194).
    private mutating func addWords(
        _ words: [String], parts: [[(text: String, hyphen: String)]], joins: [Int: Int]
    ) {
        for (index, word) in words.enumerated() where word.contains(where: \.isLetter) {
            candidates.append(
                NameCandidate(
                    text: word,
                    start: firstPieces[index],
                    end: lastPieces[index],
                    startWord: index,
                    endWord: index,
                    isParticle: joins[index] != nil
                )
            )
            guard parts[index].count > 1 else {
                continue
            }
            for (offset, part) in parts[index].enumerated()
            where part.text.contains(where: \.isLetter) {
                candidates.append(
                    NameCandidate(
                        text: part.text,
                        start: firstPieces[index] + offset,
                        end: firstPieces[index] + offset,
                        startWord: index,
                        endWord: index,
                        isParticle: false
                    )
                )
            }
        }
    }

    /// A candidate of several whole words, as a particle with its word or a surname.
    ///
    /// - Parameters:
    ///   - words: The name's words.
    ///   - first: The first word's place.
    ///   - last: The last word's place.
    ///   - joinsParticle: Whether it begins with a particle joined to its word (D-194).
    /// - Returns: The candidate.
    private func group(of words: [String], from first: Int, through last: Int, joinsParticle: Bool)
        -> NameCandidate
    {
        NameCandidate(
            text: words[first...last].joined(separator: " "),
            start: firstPieces[first],
            end: lastPieces[last],
            startWord: first,
            endWord: last,
            isParticle: false,
            joinsParticle: joinsParticle
        )
    }

    /// Joins chosen candidates, in the name's order, as the name writes them: consecutive parts
    /// of one word keep the hyphen between them (D-195), anything else takes a space.
    ///
    /// - Parameter chosen: The candidates, in order, none overlapping another.
    /// - Returns: The text.
    internal func joined(_ chosen: [NameCandidate]) -> String {
        var text = ""
        for (index, candidate) in chosen.enumerated() {
            if index > 0 {
                let previous = chosen[index - 1]
                let isSameWord =
                    previous.endWord == candidate.startWord && previous.end + 1 == candidate.start
                text += isSameWord ? hyphenAfter[previous.end] ?? " " : " "
            }
            text += candidate.text
        }
        return text
    }

    /// Whether a candidate begins the word after a particle, which lets the particle be taken
    /// before it (D-194).
    ///
    /// - Parameters:
    ///   - next: The candidate chosen after the particle.
    ///   - particle: The particle.
    /// - Returns: True when `next` starts at the first piece of the word after `particle`.
    internal func follows(_ next: NameCandidate, particle: NameCandidate) -> Bool {
        next.startWord == particle.endWord + 1 && next.start == firstPieces[next.startWord]
    }
}
