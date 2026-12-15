import PronounceKit

/// One article read into records: each pronunciation template of its lead, its spelling found
/// among the bold terms, and the kind, context, detail, and reference (`05` §3).
internal struct WikipediaArticle {
    /// The records, one for each spelling the article pronounces.
    internal private(set) var records: [Record] = []

    /// The templates and rows skipped or rejected, with their reasons (REQ-IMP-2).
    internal private(set) var rejects: [RejectedRow] = []

    /// The article's first infobox as the report names it, and the kind it gave (D-167).
    internal private(set) var infobox: (name: String, kind: EntryKind)?

    /// Reads an article.
    ///
    /// - Parameter page: The page.
    internal init(page: WikipediaPage) {
        let title = page.title
        guard !page.isDisambiguation else {
            reject(title, .disambiguationPage, text: title)
            return
        }
        let characters = Array(Wikitext.withoutComments(page.lead))
        let templates = Wikitext.templates(in: characters)
        let kind = WikipediaKind.kind(title: title, templates: templates)
        if let box = templates.first(where: { $0.depth == 0 && WikipediaKind.isInfobox($0.key) }) {
            infobox = (WikipediaKind.reportName(of: box), kind)
        }
        let sounds = templates.filter(WikipediaSounds.isPronunciation)
        guard !sounds.isEmpty else {
            reject(title, .noTemplate, text: title)
            return
        }
        let bolds = Wikitext.boldTerms(in: characters)
        var collected: [(spelling: String, prons: [RecordPronunciation])] = []
        for template in sounds {
            readTemplate(template, bolds: bolds, title: title, into: &collected)
        }
        for (spelling, prons) in collected {
            makeRecord(spelling: spelling, prons: prons, kind: kind, page: page)
        }
    }

    /// Adds pronunciations to a spelling's, skipping those with an IPA it already has.
    ///
    /// - Parameters:
    ///   - prons: The pronunciations.
    ///   - spelling: The spelling.
    ///   - collected: The spellings found so far, each with its pronunciations.
    private static func add(
        _ prons: [RecordPronunciation],
        spelling: String,
        to collected: inout [(spelling: String, prons: [RecordPronunciation])]
    ) {
        guard let index = collected.firstIndex(where: { $0.spelling == spelling }) else {
            collected.append((spelling, prons))
            return
        }
        for pron in prons where !collected[index].prons.contains(where: { $0.ipa == pron.ipa }) {
            collected[index].prons.append(pron)
        }
    }

    /// The names a template's spelling is found among: the bold terms before it, nearest first,
    /// or the lead's first bold term for a template in an infobox field (D-165, D-166).
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - bolds: The lead's bold terms.
    /// - Returns: The names as written, and those readable as plain text.
    private static func names(for template: WikiTemplate, bolds: [BoldTerm])
        -> (raw: [String], plain: [String])
    {
        let isInInfobox =
            template.outermost.map { outermost in
                WikipediaKind.isInfobox(WikiTemplate.fold(outermost))
            } ?? false
        let raw =
            isInInfobox
            ? Array(bolds.prefix(1).map(\.text))
            : bolds.filter { $0.end <= template.start }.reversed().map(\.text)
        return (raw, raw.compactMap(WikipediaText.plain))
    }

    /// Reads one pronunciation template, adding what it pronounces or a rejection.
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - bolds: The lead's bold terms.
    ///   - title: The article's title, for the log.
    ///   - collected: The spellings found so far, each with its pronunciations.
    private mutating func readTemplate(
        _ template: WikiTemplate,
        bolds: [BoldTerm],
        title: String,
        into collected: inout [(spelling: String, prons: [RecordPronunciation])]
    ) {
        let text =
            "{{" + ([template.name] + template.positional).joined(separator: "|")
            + "}}"
        switch WikipediaSounds.read(template) {
        case .failure(let reason):
            reject(title, reason, text: text)

        case .success(let sound):
            let names = Self.names(for: template, bolds: bolds)
            guard !names.raw.isEmpty else {
                reject(title, .noBoldTerm, text: text)
                return
            }
            guard !names.plain.isEmpty else {
                reject(title, .boldMarkup, text: names.raw.joined(separator: " / "))
                return
            }
            for variant in sound.variants {
                if let found = read(
                    variant,
                    sound: sound,
                    names: names.plain,
                    title: title,
                    text: text
                ) {
                    Self.add(found.prons, spelling: found.spelling, to: &collected)
                }
            }
        }
    }

    /// Reads one variant and finds its spelling, or logs a rejection.
    ///
    /// - Parameters:
    ///   - variant: The variant.
    ///   - sound: The template it belongs to.
    ///   - names: The names it may pronounce, nearest first.
    ///   - title: The article's title, for the log.
    ///   - text: The template as written, for the log.
    /// - Returns: The spelling and its pronunciations, or nil when the variant is rejected.
    private mutating func read(
        _ variant: WikipediaVariant,
        sound: WikipediaSound,
        names: [String],
        title: String,
        text: String
    ) -> (spelling: String, prons: [RecordPronunciation])? {
        let form: IPAForm = sound.isLocal ? .keepingVowelsBeforeR : .generalAmerican
        do throws(NotationError) {
            let first = try variant.readings(form: form, spelling: "")
            guard let spelling = PronouncedPart.part(of: names, readings: first) else {
                reject(title, .nothingFits, text: text)
                return nil
            }
            let readings = try variant.readings(form: form, spelling: spelling)
            let label: PronunciationLabel? = sound.isLocal ? .local : nil
            return (spelling, readings.map { RecordPronunciation(ipa: $0.text, label: label) })
        } catch {
            reject(title, .notation(error), text: text)
            return nil
        }
    }

    /// Makes a record, or a rejection when it breaks a rule of `04` (REQ-REC-1).
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - prons: Its pronunciations.
    ///   - kind: The article's kind.
    ///   - page: The page.
    private mutating func makeRecord(
        spelling: String, prons: [RecordPronunciation], kind: EntryKind, page: WikipediaPage
    ) {
        // D-160: a name has no context and no detail; its title is only the reference.
        let isName = kind == .name
        let detail = isName ? nil : page.shortDescription.flatMap(WikipediaText.html)
        do {
            records.append(
                try Record(
                    spelling: spelling,
                    kind: kind,
                    pronunciations: prons,
                    context: isName ? "" : page.title,
                    detail: detail?.isEmpty == false ? detail : nil,
                    reference: page.title
                ))
        } catch {
            reject(page.title, .record(error), text: spelling)
        }
    }

    /// Logs a rejection.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - reason: Why.
    ///   - text: What was rejected, as written.
    private mutating func reject(_ title: String, _ reason: RejectReason, text: String) {
        rejects.append(RejectedRow(location: title, reason: reason, text: text))
    }
}
