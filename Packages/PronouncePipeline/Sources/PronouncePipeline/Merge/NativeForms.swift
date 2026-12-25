import PronounceKit

/// How an entry's own languages write and say it, each language and spelling once (REQ-MRG-13,
/// D-472 to D-475).
internal struct NativeForms {
    /// One pronunciation of another language as it stands while the forms are settled.
    private struct Form {
        /// The pronunciation.
        var unit: MergeUnit

        /// The spelling's exact text, or nil where the form has none.
        var text: ExactText?

        /// Whether the form's spelling is the entry's own but for capitals, which the card has
        /// already.
        var isEntrysOwn = false

        /// The language.
        var language: LanguageTag { unit.pronunciation.language }

        /// Whether the AI gives it.
        var isGenerated: Bool { unit.source == PipelineConstants.generated }

        /// Whether it has a sound.
        var hasSound: Bool { !unit.pronunciation.ipa.isEmpty }
    }

    /// What makes two forms one: the language, the spelling, and the sound.
    private struct Key: Hashable {
        /// The language.
        let language: LanguageTag

        /// The spelling, or nil.
        let text: ExactText?

        /// The sound, or no text.
        let ipa: ExactText
    }

    /// The forms, in the entry's order.
    internal private(set) var merged: [MergedPronunciation] = []

    /// How many forms or spellings of the AI's a source overruled.
    internal private(set) var overruled = 0

    /// How many forms are over the limits of a name (P-ENT-8, P-ENT-9).
    internal private(set) var overLimit = 0

    /// Settles the forms of one entry.
    ///
    /// - Parameters:
    ///   - units: The entry's pronunciations, of which only those of other languages count.
    ///   - spelling: The entry's spelling.
    ///   - kind: Its kind: only a `name` may have a language alone, and has limits.
    internal init(of units: [MergeUnit], spelling: String, kind: EntryKind) {
        var forms = units.filter { !$0.pronunciation.language.isAmericanEnglish }.map { unit in
            Form(unit: unit, text: unit.pronunciation.written.map { ExactText($0.text) })
        }
        guard !forms.isEmpty else {
            return
        }
        overrule(&forms)
        for index in forms.indices {
            let written = forms[index].unit.pronunciation.written
            if let written, !written.isShown(beside: spelling) {
                forms[index].isEntrysOwn = true
                forms[index].text = nil
            }
        }
        let groups = Self.grouped(Self.completed(forms))
        merged = groups.map(MergedPronunciation.init).sorted(by: MergedPronunciation.precedes)
        let languages = Set(merged.filter { !$0.isLanguageAlone }.map(\.language))
        merged.removeAll { form in
            form.isLanguageAlone && (kind != .name || languages.contains(form.language))
        }
        if kind == .name {
            limit()
        }
    }

    /// Forms with the language's only spelling where they have none of their own, unless a form of
    /// the language says that the entry's own spelling is one of its.
    ///
    /// - Parameter forms: The forms.
    /// - Returns: The forms, in the same order.
    private static func completed(_ forms: [Form]) -> [Form] {
        var texts: [LanguageTag: Set<ExactText>] = [:]
        for form in forms {
            if let text = form.text {
                texts[form.language, default: []].insert(text)
            }
        }
        let own = Set(forms.filter(\.isEntrysOwn).map(\.language))
        return forms.map { form in
            guard form.text == nil, !own.contains(form.language),
                let known = texts[form.language], known.count == 1
            else {
                return form
            }
            var completed = form
            completed.text = known.first
            completed.unit = form.unit.writing(
                forms.first { $0.language == form.language && $0.text == known.first }?
                    .unit.pronunciation.written)
            return completed
        }
    }

    /// The pronunciations of each form: the same language, spelling, and sound, one without a
    /// sound joining the best sound of its spelling.
    ///
    /// - Parameter forms: The forms.
    /// - Returns: The groups, in any order.
    private static func grouped(_ forms: [Form]) -> [[MergeUnit]] {
        let sounds = Dictionary(grouping: forms.filter(\.hasSound)) { form in
            Key(language: form.language, text: form.text, ipa: ExactText(""))
        }
        .compactMapValues { rivals in
            rivals.map(\.unit).min(by: MergedPronunciation.outranks)?.pronunciation.ipa
        }
        let groups = Dictionary(grouping: forms) { form in
            let silent = Key(language: form.language, text: form.text, ipa: ExactText(""))
            let ipa = form.hasSound ? form.unit.pronunciation.ipa : sounds[silent] ?? ""
            return Key(language: form.language, text: form.text, ipa: ExactText(ipa))
        }
        return groups.map { key, members in
            // The entry's own spelling is not kept, whoever writes it.
            members.map { key.text == nil ? $0.unit.writing(nil) : $0.unit }
        }
    }

    /// Takes out what the AI says where a source says otherwise: its form in a language no source
    /// names, and its spelling and its sound in one whose spelling or sound a source gives (D-481).
    ///
    /// - Parameter forms: The forms, which it changes.
    private mutating func overrule(_ forms: inout [Form]) {
        let sourced = forms.filter { !$0.isGenerated }
        guard !sourced.isEmpty else {
            return
        }
        let languages = Set(sourced.map(\.language))
        let count = forms.count
        forms.removeAll { $0.isGenerated && !languages.contains($0.language) }
        overruled += count - forms.count
        for index in forms.indices where forms[index].isGenerated {
            let known = sourced.filter { $0.language == forms[index].language }.compactMap(\.text)
            if let text = forms[index].text, !known.isEmpty, !known.contains(text) {
                forms[index].text = nil
                forms[index].unit = forms[index].unit.writing(nil)
                overruled += 1
            }
            overruleSound(of: &forms[index], sourced: sourced)
        }
    }

    /// Takes out the AI's sound where a source gives one in its language; one that a source gives
    /// alike stays, and joins it (D-481).
    ///
    /// - Parameters:
    ///   - form: The AI's form, which it changes.
    ///   - sourced: The sources' forms.
    private mutating func overruleSound(of form: inout Form, sourced: [Form]) {
        let sounded = sourced.filter { $0.hasSound && $0.language == form.language }
        guard form.hasSound, !sounded.isEmpty else {
            return
        }
        let ipa = form.unit.pronunciation.ipa
        if let same = sounded.first(where: { $0.unit.pronunciation.ipa == ipa }) {
            form.text = same.text
            form.unit = form.unit.writing(same.unit.pronunciation.written)
        } else {
            form.unit = form.unit.silent
            overruled += 1
        }
    }

    /// Orders a name's forms by how many bearers Wikidata counts, language by language, and keeps
    /// the first of them (P-ENT-8, P-ENT-9).
    private mutating func limit() {
        let ranked = merged.enumerated()
            .sorted { first, second in
                let places = (first.element.wikidataPlace, second.element.wikidataPlace)
                return places.0 != places.1 ? places.0 < places.1 : first.offset < second.offset
            }
            .map(\.element)
        var languages: [LanguageTag] = []
        // D-482: a language the name comes from is before the others.
        for form in ranked.filter(\.isOfOrigin) + ranked where !languages.contains(form.language) {
            languages.append(form.language)
        }
        var kept: [MergedPronunciation] = []
        for language in languages.prefix(PipelineConstants.languagesOfName) {
            var spellings: [ExactText] = []
            // D-474: one sound has many writings in Chinese characters, so where Wikidata counts
            // the bearers of some, one that it leaves out is rare.
            let isCounted = ranked.contains { form in
                form.language == language && form.wikidataPlace != .max
                    && form.written.map { WritingScript.isWritten($0.text, in: ["Hani"]) } == true
            }
            for form in ranked where form.language == language {
                guard let text = form.written.map({ ExactText($0.text) }) else {
                    kept.append(form)
                    continue
                }
                if isCounted, form.wikidataPlace == .max {
                    continue
                }
                if !spellings.contains(text) {
                    spellings.append(text)
                }
                if spellings.prefix(PipelineConstants.spellingsOfLanguage).contains(text) {
                    kept.append(form)
                }
            }
        }
        overLimit += merged.count - kept.count
        merged = kept
    }
}
