import Foundation
import PronounceKit

/// Reads Wikipedia's pronunciation templates: `{{IPAc-en}}` and the English `{{IPA}}` (`05` §3,
/// D-161, D-162).
internal enum WikipediaSounds {
    /// The folded name of the accent-neutral template.
    private static let accentNeutralTemplate = "ipac-en"

    /// The folded name of the general template.
    private static let generalTemplate = "ipa"

    /// The leading labels of `{{IPAc-en}}`, from Wikipedia's module (D-161).
    private static let accentNeutralLabels: Set<String> = [
        "lang", "pron", "local", "ipa", "also", "uk", "us", "uklang", "uslang", "ukalso", "usalso",
        "alsouk", "alsous",
    ]

    /// The labels that mark a template British (`05` §3, D-222).
    private static let britishLabels: Set<String> = ["uk", "uklang", "ukalso", "alsouk"]

    /// The labels that mark a template American.
    private static let americanLabels: Set<String> = ["us", "uslang", "usalso", "alsous"]

    /// The label of a local pronunciation in `{{IPAc-en}}` (D-162).
    private static let localLabel = "local"

    /// The label codes of `{{IPA}}` that give `local` (D-162).
    private static let generalLocalLabels: Set<String> = ["local", "localpron"]

    /// Where the label code of the general template stands among its positional parameters:
    /// after the language and the transcription (D-162).
    private static let generalLabelIndex = 2

    /// The free-text label that gives `local` (D-162).
    private static let locallyText = "locally"

    /// The languages of `{{IPA}}` that are read whatever their label (D-162).
    private static let americanLanguages: Set<String> = ["en", "en-us"]

    /// The start of another English region's language code.
    private static let englishRegionPrefix = "en-"

    /// The named parameter of a free-text label.
    private static let labelParameter = "label"

    /// Whether a template is a pronunciation template the importer reads.
    ///
    /// - Parameter template: The template.
    /// - Returns: True for `{{IPAc-en}}` and `{{IPA}}`.
    internal static func isPronunciation(_ template: WikiTemplate) -> Bool {
        [accentNeutralTemplate, generalTemplate].contains(template.key)
    }

    /// Reads a pronunciation template.
    ///
    /// - Parameter template: The template, `{{IPAc-en}}` or `{{IPA}}`.
    /// - Returns: Its label and variants, or why it is skipped.
    internal static func read(_ template: WikiTemplate) -> Result<WikipediaSound, RejectReason> {
        template.key == accentNeutralTemplate ? accentNeutral(template) : general(template)
    }

    /// Reads `{{IPAc-en}}`: its leading labels, then its variants (D-161).
    ///
    /// - Parameter template: The template.
    /// - Returns: Its label and variants, or `britishOnly`.
    private static func accentNeutral(_ template: WikiTemplate) -> Result<
        WikipediaSound, RejectReason
    > {
        var parameters = template.positional[...]
        var labels: Set<String> = []
        while let first = parameters.first {
            let label = first.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard accentNeutralLabels.contains(label) else {
                break
            }
            labels.insert(label)
            parameters.removeFirst()
        }
        if !labels.isDisjoint(with: britishLabels), labels.isDisjoint(with: americanLabels) {
            return .failure(.britishOnly)
        }
        let variants = WikipediaReader.variants(of: Array(parameters)).map { variant in
            WikipediaVariant.accentNeutral(variant)
        }
        return .success(WikipediaSound(isLocal: labels.contains(localLabel), variants: variants))
    }

    /// Reads an English `{{IPA}}`: its language, label, and transcription (D-162).
    ///
    /// - Parameter template: The template.
    /// - Returns: Its label and variant, or why it is skipped.
    private static func general(_ template: WikiTemplate) -> Result<WikipediaSound, RejectReason> {
        let positional = template.positional.map { parameter in
            parameter.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard positional.count > 1 else {
            return .failure(.otherLanguage(positional.first ?? ""))
        }
        let language = positional[0].lowercased()
        guard americanLanguages.contains(language) || language.hasPrefix(englishRegionPrefix)
        else {
            return .failure(.otherLanguage(positional[0]))
        }
        let labelCode =
            positional.count > generalLabelIndex ? positional[generalLabelIndex].lowercased() : ""
        // D-222: a British-only label skips an {{IPA}} as it does an {{IPAc-en}}.
        if britishLabels.contains(labelCode) {
            return .failure(.britishOnly)
        }
        var isLocal = generalLocalLabels.contains(labelCode)
        if let text = template.named[labelParameter] {
            let label = text.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " :"))
            guard label == locallyText else {
                return .failure(.freeTextLabel(text))
            }
            isLocal = true
        }
        if !americanLanguages.contains(language), !isLocal {
            return .failure(.otherEnglishRegion(positional[0]))
        }
        return .success(WikipediaSound(isLocal: isLocal, variants: [.generalIPA(positional[1])]))
    }
}
