import Foundation
import PronounceFlow
import PronounceKit

/// Reads the names of other languages in the Wiktionary extract, for the native forms of names, and
/// what the English entries say of where a name comes from (D-475).
internal struct WiktionaryNamesPass {
    /// A native form: a language and how it writes the name.
    private struct Form: Hashable {
        /// The language.
        let language: LanguageTag

        /// The spelling.
        let written: ExactText
    }

    /// What the entries of one native form give.
    private struct Sounded {
        /// The form.
        let form: Form

        /// The spelling, with its traditional form.
        let written: NativeSpelling

        /// The first sound, or no text.
        var ipa: String
    }

    /// What a line about a name holds in some sense's categories.
    private static let markers = WiktionaryTags.personalNameCategories.map { Array($0.utf8) }

    /// What the line of an English proper noun holds, a personal name or not.
    private static let englishMarkers = [
        #""lang_code": "\#(WiktionaryTags.english)""#, #""pos": "\#(WiktionaryTags.properNoun)""#,
    ]
    .map { Array($0.utf8) }

    /// Decodes the lines.
    private let decoder = JSONDecoder()

    /// What the English entries say of where the names come from.
    internal private(set) var origins = NameOrigins.unknown

    /// The rows rejected or skipped.
    internal private(set) var rejects: [RejectedRow] = []

    /// The names of living languages, English included, that Wiktionary writes in Latin letters and
    /// that are not only a form of another, which `gaps` may ask about (REQ-GEN-1, D-470).
    internal private(set) var latinNames: Set<ExactText> = []

    /// The names in Latin letters that Wiktionary reconstructs, whatever else has them.
    private var reconstructed: Set<ExactText> = []

    /// Those that some language wrote, living or not.
    private var attested: Set<ExactText> = []

    /// The names in Latin letters that Wiktionary only reconstructs: nobody ever wrote
    /// *Agiþewaz* or *Werkingetorix*, so an AI's answer for one names nothing (D-521).
    internal var reconstructedNames: Set<ExactText> { reconstructed.subtracting(attested) }

    /// The spellings in Latin letters, in the order they first appeared.
    private var order: [ExactText] = []

    /// The forms of each spelling, in order, with the first sound of each.
    private var forms: [ExactText: [Sounded]] = [:]

    /// Whether a text holds letters of the Latin script and no others, and at least one.
    ///
    /// - Parameter text: The text.
    /// - Returns: True for *Nguyễn*, false for 高橋.
    private static func isLatin(_ text: String) -> Bool {
        let key = SpellingKeys.searchKey(text)
        return key.contains(where: \.isLetter)
            && key.filter(\.isLetter).unicodeScalars.allSatisfy { ("a"..."z").contains($0) }
    }

    /// The first transcription that `03` §6 accepts, in Japanese the first that says the name.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - spelling: The name in Latin letters.
    ///   - language: The entry's language.
    /// - Returns: The sound, or no text when none is accepted.
    private static func sound(
        of entry: WiktionaryEntry, as spelling: String, language: LanguageTag
    ) -> String {
        let accepted = entry.sounds.compactMap(\.ipa).filter { transcription in
            WiktionaryImporter.undelimited(transcription).map { text in
                (try? OriginalIPA(text)) != nil
            } ?? false
        }
        let chosen =
            language.languageSubtag == JapaneseReading.language
            ? JapaneseReading.choose(from: accepted, saying: spelling, written: entry.word)
            : accepted.first
        return chosen.flatMap(WiktionaryImporter.undelimited)
            .flatMap { try? OriginalIPA($0) }?.text ?? ""
    }

    /// Reads one line.
    ///
    /// - Parameter line: The line.
    internal mutating func read(_ line: Data) {
        guard
            Self.markers.contains(where: line.containsBytes)
                || Self.englishMarkers.allSatisfy(line.containsBytes),
            let entry = try? decoder.decode(WiktionaryEntry.self, from: line),
            let code = entry.langCode
        else {
            return
        }
        let categories = entry.senseCategories.filter { category in
            WiktionaryTags.personalNameCategories.contains { category.contains($0) }
        }
        guard !categories.isEmpty else {
            // D-482: the entry of a place or a river still says which language comes first.
            if code == WiktionaryTags.english, entry.pos == WiktionaryTags.properNoun {
                origins.addOther(entry.etymology, of: entry.word)
            }
            return
        }
        if Self.isLatin(entry.word) {
            let name = ExactText(entry.word)
            if entry.isReconstructed {
                reconstructed.insert(name)
            } else {
                attested.insert(name)
                if !entry.isOnlyForm, WiktionaryLanguage.isLiving(code) {
                    latinNames.insert(name)
                }
            }
        }
        if code == WiktionaryTags.english {
            origins.add(
                (entry.glosses + [entry.etymology]).joined(separator: "\n"), of: entry.word)
            return
        }
        // Another language's way to write a foreign name is not that name's native form.
        guard !categories.allSatisfy({ $0.contains(WiktionaryTags.rendering) }),
            WiktionaryLanguage.isLiving(code)
        else {
            return
        }
        read(entry, code: code)
    }

    /// Reads a name of a living language.
    ///
    /// - Parameters:
    ///   - entry: The entry.
    ///   - code: Its language's Wiktionary code.
    private mutating func read(_ entry: WiktionaryEntry, code: String) {
        let reject = { (reason: RejectReason) in
            RejectedRow(location: "\(entry.word) (\(code))", reason: reason, text: entry.word)
        }
        guard let standard = WiktionaryLanguage.standard(code), let language = LanguageTag(standard)
        else {
            rejects.append(reject(.nonstandardLanguage(code)))
            return
        }
        guard LanguageNames.knownName(of: language) != nil else {
            rejects.append(reject(.unnamedLanguage(code)))
            return
        }
        let latin = [entry.word] + entry.romanizations
        guard let spelling = latin.first(where: Self.isLatin) else {
            rejects.append(reject(.noLatinSpelling))
            return
        }
        // Arabic's section has the Hebrew letters of Judeo-Arabic (*Yusuf*, יוסף). A language whose
        // scripts the system does not know keeps its spelling.
        guard
            WritingScript.scripts(of: language).isEmpty
                || WritingScript.isWritten(entry.word, in: language)
        else {
            rejects.append(reject(.otherScript(language.code)))
            return
        }
        let written = NativeSpelling.simplified(entry.word, language: language)
        let form = Form(language: language, written: ExactText(written.text))
        let key = ExactText(spelling)
        if forms[key] == nil {
            order.append(key)
        }
        let ipa = Self.sound(of: entry, as: spelling, language: language)
        guard let index = forms[key]?.firstIndex(where: { $0.form == form }) else {
            forms[key, default: []].append(Sounded(form: form, written: written, ipa: ipa))
            return
        }
        if forms[key]?[index].ipa.isEmpty == true {
            forms[key]?[index].ipa = ipa
        }
    }

    /// Makes the records, one for each spelling in Latin letters, and the rows that make none.
    ///
    /// - Returns: The records in order, and the spellings rejected with their reasons.
    internal func records() -> (records: [Record], rejects: [RejectedRow]) {
        var records: [Record] = []
        var refused: [RejectedRow] = []
        for spelling in order {
            let pronunciations = (forms[spelling] ?? []).map { form in
                RecordPronunciation(
                    ipa: form.ipa,
                    language: form.form.language,
                    label: .original,
                    written: form.written
                )
            }
            do {
                records.append(
                    try Record(
                        spelling: spelling.text, kind: .name, pronunciations: pronunciations))
            } catch {
                refused.append(
                    RejectedRow(
                        location: spelling.text, reason: .record(error), text: spelling.text))
            }
        }
        return (records, refused)
    }
}
