import PronounceKit

/// One article read into records: each pronunciation template of its lead, its spelling found
/// among the bold terms, and the kind, context, detail, and reference (`05` §3).
internal struct WikipediaArticle {
    /// How the log names an infobox parameter without a name (D-203).
    private static let positionalField = "(positional)"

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
        let kind = WikipediaKind.kind(
            title: title, templates: templates, shortDescription: page.shortDescription)
        if let box = WikipediaKind.firstInfobox(in: templates) {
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
            readTemplate(template, bolds: bolds, title: title, kind: kind, into: &collected)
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

    /// Whether a template stands inside an infobox.
    ///
    /// - Parameter template: The template.
    /// - Returns: True when its outermost template is an infobox.
    private static func isInInfobox(_ template: WikiTemplate) -> Bool {
        template.outermost.map { outermost in
            WikipediaKind.isInfobox(WikiTemplate.fold(outermost))
        } ?? false
    }

    /// Whether an infobox field is the pronunciation field, the one whose templates are read
    /// (D-203): its name, without a number at its end, is one of the names infoboxes give it.
    ///
    /// - Parameter field: The field's folded name, or nil for a positional parameter.
    /// - Returns: True for the pronunciation field.
    private static func isPronunciationField(_ field: String?) -> Bool {
        guard let field else {
            return false
        }
        let name = String(field.reversed().drop { $0.isNumber || $0 == " " }.reversed())
        return PipelineConstants.pronunciationFields.contains(name)
    }

    /// The names a template's spelling is found among: the bold terms before it, nearest first,
    /// or the lead's first bold term for a template in an infobox field (D-165, D-166).
    ///
    /// For a person, the article's title without its parenthesized part comes first (D-204).
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - bolds: The lead's bold terms.
    ///   - title: The article's title.
    ///   - kind: The article's kind.
    /// - Returns: The names as written, and those readable as plain text.
    private static func names(
        for template: WikiTemplate, bolds: [BoldTerm], title: String, kind: EntryKind
    ) -> (raw: [String], plain: [String]) {
        let raw =
            isInInfobox(template)
            ? Array(bolds.prefix(1).map(\.text))
            : bolds.filter { $0.end <= template.start }.reversed().map(\.text)
        let plain = raw.compactMap(WikipediaText.plain)
        guard kind == .person else {
            return (raw, plain)
        }
        return (raw, [WikipediaKind.withoutParentheses(title)] + plain)
    }

    /// Reads one pronunciation template, adding what it pronounces or a rejection.
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - bolds: The lead's bold terms.
    ///   - title: The article's title, for the log and for a person's spelling.
    ///   - kind: The article's kind.
    ///   - collected: The spellings found so far, each with its pronunciations.
    private mutating func readTemplate(
        _ template: WikiTemplate,
        bolds: [BoldTerm],
        title: String,
        kind: EntryKind,
        into collected: inout [(spelling: String, prons: [RecordPronunciation])]
    ) {
        let text =
            "{{" + ([template.name] + template.positional).joined(separator: "|")
            + "}}"
        // D-203: of an infobox, only the pronunciation field is read.
        if Self.isInInfobox(template), !Self.isPronunciationField(template.field) {
            reject(title, .infoboxField(template.field ?? Self.positionalField), text: text)
            return
        }
        switch WikipediaSounds.read(template) {
        case .failure(let reason):
            reject(title, reason, text: text)

        case .success(let sound):
            let names = Self.names(for: template, bolds: bolds, title: title, kind: kind)
            guard !names.plain.isEmpty else {
                guard !names.raw.isEmpty else {
                    reject(title, .noBoldTerm, text: text)
                    return
                }
                reject(title, .boldMarkup, text: names.raw.joined(separator: " / "))
                return
            }
            // REQ-IMP-4, D-202: the part of the names a reading pronounces, sought by the kind.
            let part = { (readings: [AmericanIPA]) in
                PronouncedPart.part(of: names.plain, readings: readings, kind: kind)
            }
            for variant in sound.variants {
                if let found = read(variant, sound: sound, part: part, title: title, text: text) {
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
    ///   - part: The part of the article's names that readings pronounce, nil when none fits
    ///     (REQ-IMP-4).
    ///   - title: The article's title, for the log.
    ///   - text: The template as written, for the log.
    /// - Returns: The spelling and its pronunciations, or nil when the variant is rejected.
    private mutating func read(
        _ variant: WikipediaVariant,
        sound: WikipediaSound,
        part: ([AmericanIPA]) -> String?,
        title: String,
        text: String
    ) -> (spelling: String, prons: [RecordPronunciation])? {
        let form: IPAForm = sound.isLocal ? .keepingVowelsBeforeR : .generalAmerican
        do throws(NotationError) {
            let first = try variant.readings(form: form, spelling: "")
            guard let spelling = part(first) else {
                reject(title, .nothingFits, text: text)
                return nil
            }
            // D-190: once REQ-IMP-4 has chosen the spelling, t then ʃ (or d then ʒ) written as
            // two tokens is read as tʃ (dʒ), unless the spelling has t before sh (d before zh,
            // s, or g). Readings that become the same are kept once.
            var readings: [AmericanIPA] = []
            for reading in try variant.readings(form: form, spelling: spelling) {
                let joined: AmericanIPA
                do throws(IPAError) {
                    joined = try reading.joiningAffricates(spelling: spelling, form: form)
                } catch {
                    throw NotationError.invalid(error)
                }
                if !readings.contains(joined) {
                    readings.append(joined)
                }
            }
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
        // D-411: "List of cemeteries in Idaho" says how Idaho is said, not what it is.
        let isList = PipelineConstants.listTitleBeginnings.contains(where: page.title.hasPrefix)
        let context = isName ? "" : (isList ? spelling : page.title)
        let described =
            isName || isList ? nil : page.shortDescription.flatMap(WikipediaText.html)
        let detail = described?.isEmpty == false ? described : nil
        let make = { (detail: String?) throws(RecordError) -> Record in
            try Record(
                spelling: spelling,
                kind: kind,
                pronunciations: prons,
                context: context,
                detail: detail,
                reference: page.title
            )
        }
        do {
            records.append(try make(detail))
        } catch {
            // D-222: a short description that fails the text check is left out and counted.
            guard let detail, let record = try? make(nil) else {
                reject(page.title, .record(error), text: spelling)
                return
            }
            records.append(record)
            reject(page.title, .detailDropped, text: detail)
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
