import PronounceKit

/// What the review is still to be asked of Wikidata's native spellings (REQ-REV-16).
internal struct NativeReview: Sendable, Hashable {
    /// The parts that `planted(among:)` cuts a list in.
    private static let halves = 2

    /// The lines to ask, the most popular names first.
    internal private(set) var lines: [NativeLine] = []

    /// The lines whose answer is certain.
    internal private(set) var controls: [NativeLine] = []

    /// The spellings one reviewer found wrong, to be asked of a second one.
    internal private(set) var proposals: [ReviewProposal] = []

    /// Nothing to ask.
    internal init() {
        // Every list starts empty.
    }

    /// Finds what is to be asked.
    ///
    /// - Parameters:
    ///   - entries: The dictionary's entries.
    ///   - answers: The accepted answers.
    ///   - looks: What the second reviewers said.
    ///   - popularity: The figures of the search keys.
    internal init(
        entries: [Entry], answers: NativeAnswers, looks: LookAnswers, popularity: [String: Int]
    ) {
        let figure = { (name: String) in popularity[SpellingKeys.searchKey(name)] ?? 0 }
        var asked: [(line: NativeLine, popularity: Int)] = []
        var settled: [NativeLine] = []
        var seen: Set<String> = []
        for entry in entries where entry.kind == .name {
            let forms = entry.pronunciations.filter { $0.label == .original }
            let alone = Self.subjects(forms.filter { $0.sources == [PipelineConstants.wikidata] })
                .filter { form in
                    let identity = form.identity(of: entry.spelling)
                    return !answers.asked.contains(identity) && seen.insert(identity).inserted
                }
            if !alone.isEmpty {
                asked.append(
                    (NativeLine(name: entry.spelling, forms: alone), figure(entry.spelling)))
            }
            let agreed = Self.subjects(
                forms.filter { form in
                    form.sources.contains(PipelineConstants.wikidata)
                        && form.sources.contains(PipelineConstants.wiktionary)
                })
            if !agreed.isEmpty {
                settled.append(NativeLine(name: entry.spelling, forms: agreed, expected: []))
            }
        }
        lines = asked.sorted { first, second in
            first.popularity != second.popularity
                ? first.popularity > second.popularity
                : first.line.name.precedesInCodePoints(second.line.name)
        }
        .map(\.line)
        controls = settled + Self.planted(among: settled)
        proposals = answers.doubted(popularity: figure).values
            .filter { looks.verdict(on: $0) == .notAsked }
    }

    /// The spellings of some native forms, each once.
    ///
    /// - Parameter forms: The forms.
    /// - Returns: The spellings, in order.
    private static func subjects(_ forms: [Pronunciation]) -> [NativeSubject] {
        var subjects: [NativeSubject] = []
        for form in forms {
            guard let written = form.written else {
                continue
            }
            let subject = NativeSubject(
                language: form.language.code,
                written: written.text,
                traditional: written.traditional
            )
            if !subjects.contains(subject) {
                subjects.append(subject)
            }
        }
        return Array(subjects.prefix(NativeLine.letters.count))
    }

    /// Lines with another name's spelling planted in the place of the first one.
    ///
    /// - Parameter settled: The lines with nothing wrong.
    /// - Returns: The lines, each with the place of what was planted.
    private static func planted(among settled: [NativeLine]) -> [NativeLine] {
        let ordered = settled.sorted { $0.name.precedesInCodePoints($1.name) }
        let byLanguage = Dictionary(grouping: ordered) { $0.forms.first?.language ?? "" }
        return byLanguage.sorted { $0.key < $1.key }.flatMap { _, lines in
            lines.enumerated().compactMap { place, line -> NativeLine? in
                // Half way round, so that no name near it in the alphabet, which may share a
                // spelling, lends its own.
                let other = lines[(place + lines.count / halves) % lines.count]
                guard let planted = other.forms.first, let first = line.forms.first,
                    !line.forms.contains(planted), planted.written.first != first.written.first
                else {
                    return nil
                }
                return NativeLine(
                    name: line.name, forms: [planted] + line.forms.dropFirst(), expected: [0])
            }
        }
    }
}
