import Foundation
import PronounceKit

/// The fixed names and lists of the kaikki.org extract that the Wiktionary importer reads (`05`
/// §3, D-139 to D-144, D-148), each cited by its decision.
///
/// The tag lists classify every tag and raw tag that the pronunciations of the dump of October
/// 1, 2026 carry; a tag in none of them rejects its pronunciation, so a new dump cannot slip a
/// new tag through (REQ-IMP-2). A sound's `topics` are not read (D-218), and its free-text
/// note is read by `WiktionarySelection`.
internal enum WiktionaryTags {
    /// The tag of a sense that only says what word a misspelling stands for (REQ-MRG-17).
    internal static let misspelling = "misspelling"

    /// The language code of English entries.
    internal static let english = "en"

    /// The tag of a form that is a romanization (D-148).
    internal static let romanization = "romanization"

    /// A-7: the tags of American English.
    internal static let american: Set<String> = ["US", "General-American"]

    /// A-7, D-140: the tags of another accent, region, or language, the regions of the US
    /// included; "imitating" marks a foreign accent's imitation.
    internal static let otherAccents: Set<String> = [
        "Africa", "African-American-Vernacular-English", "Anglian", "Appalachia", "Arabicized",
        "Atlantic-Canada", "Australia", "Australian", "Bangladesh", "Boston", "British", "Brunei",
        "California", "Canada", "Canadian", "Cantonese", "Caribbean", "Castilian-Spanish",
        "Central", "China", "Chinese", "Classical-Latin", "Cockney", "Commonwealth", "Cork",
        "Cornwall", "Cumbria", "Dutch", "East", "East-Anglia", "East-Coast", "Eastern",
        "Eastern-New-England", "England", "Essex", "Estuary-English", "France", "French",
        "General-Australian", "General-South-African", "Geordie", "German", "Germany", "Guangdong",
        "Guangzhou", "Hawaii", "Hiberno-English", "Hong Kong", "Hong-Kong", "India",
        "Inland-Northern-American",
        "Iran", "Ireland", "Irish", "Jamaica", "Japan", "Jewish", "Kent", "Latin", "Latinate",
        "London", "Louisiana", "Maine", "Malaysia", "Mid-Atlantic", "Midlands", "Midwestern-US",
        "Mongolian", "Multicultural-London-English", "Munster", "Nepal", "Nevada", "New-England",
        "New-Jersey", "New-York", "New-York-City", "New-Zealand", "Nigeria", "Norfolk", "North",
        "Northeastern", "Northern", "Northern-England", "Northern-English", "Northern-Ireland",
        "Northern-US", "Northumbria", "Northwestern", "Ontario", "Orkney", "Pakistan",
        "Pennsylvania", "Philadelphia", "Philippine", "Philippines", "Puerto-Rico", "Quebec",
        "Received-Pronunciation", "Russian", "Scotland", "Sheffield", "Singapore",
        "Singapore-English", "Sinological-IPA", "South", "South-Africa", "South-African",
        "South-Asia", "South-Wales", "Southern", "Southern-England", "Southern-US", "Spain",
        "Spanish", "Sri-Lanka", "Standard", "Standard-Cantonese", "Standard-Tagalog", "Tasmania",
        "Tasmanian", "Texas",
        "UK", "Ulster", "Virginia", "Wales", "Wearside", "Welsh-English", "West", "West-Country",
        "West-Midlands", "Western", "Yiddish-influenced", "Yorkshire", "imitating",
    ]

    /// R2-27, D-140: the tags of another accent that name a region of the US, so that a sound
    /// tagged US as well is still another accent (`Southern-US`, `US`).
    internal static let americanRegions: Set<String> = [
        "Appalachia", "Boston", "California", "East-Coast", "Eastern-New-England", "Hawaii",
        "Inland-Northern-American", "Louisiana", "Maine", "Mid-Atlantic", "Midwestern-US",
        "Nevada", "New-England", "New-Jersey", "New-York", "New-York-City", "Northeastern",
        "Northern-US", "Northwestern", "Pennsylvania", "Philadelphia", "Southern-US", "Texas",
        "Virginia",
    ]

    /// R2-27, D-140: the tags of a compass direction, which name a region of the US when a
    /// sound tagged US names no other accent (`Southern`, `US`), and of another country's
    /// accent otherwise (`British`, `General-American`, `Southern`, `Standard`).
    internal static let directions: Set<String> = [
        "Central", "East", "Eastern", "North", "Northern", "South", "Southern", "West", "Western",
    ]

    /// D-218, D-232: the tags of a merger, which count as another accent when they are a sound's
    /// only tags besides US and General American (*men* /mɪn/ for pin–pen); beside another tag,
    /// as in *monitor*'s Atlantic-Canada, General-American, cot-caught-merger, they do not.
    internal static let mergers: Set<String> = [
        "cot-caught-merger", "Mary-marry-merry-merger", "pin-pen-merger",
    ]

    /// D-218: the parts of a note that name a standard accent; a note made only of them, with
    /// General American among them, is no note (*lead* /lɛd/, "Received Pronunciation, General
    /// American, CA]").
    internal static let noteAccents: Set<String> = [
        "General American", "Received Pronunciation", "CA", "Canada", "Canadian", "US", "UK",
        "Australia", "New Zealand",
    ]

    /// D-218: the part of a note that names General American.
    internal static let generalAmericanNote = "General American"

    /// D-218: the characters that separate and surround the parts of a note.
    internal static let noteSeparators: Set<Character> = [",", ";"]

    /// D-218: the characters trimmed from each part of a note, such as a stray bracket.
    internal static let noteTrimmed = CharacterSet(charactersIn: " []().")

    /// D-232: the words that may open a part of a note naming an accent feature, longest first
    /// (*without the cot–caught merger*).
    internal static let featureOpenings = ["without the ", "with the ", "without ", "with "]

    /// D-232: the parts of a note that are an accent feature by themselves.
    internal static let featureNames: Set<String> = ["rhotic", "non-rhotic"]

    /// D-232: the endings of the last word of a part of a note naming an accent feature: a
    /// merger, a split, a distinction, /æ/ raising, flapping, or yod-dropping (*cot–caught
    /// merger*, *foot–strut split*, *weak vowel distinction*, *t-flapping*).
    internal static let featureEndings = [
        "merger", "split", "distinction", "raising", "flapping", "dropping",
    ]

    /// D-232: the most words a feature's name may have before its ending (*weak vowel
    /// merger*); a longer part, such as "Northern US or with the cot–caught merger", is a usage.
    internal static let featureNameWords = 2

    /// D-232: the word that may follow a feature with the sound it is limited to (*without /æ/
    /// raising before /ɡ/*).
    internal static let featureContext = "before"

    /// D-232: the words of that limit, the word "before" and the sound.
    internal static let featureContextWords = 2

    /// The qualifiers that skip a pronunciation (D-140).
    ///
    /// "Early" marks Early Modern English, and "historical" and "historic" are read as "dated".
    internal static let skipped: Set<String> = [
        "obsolete", "archaic", "dated", "Early", "proscribed", "nonstandard", "dialectal",
        "regional", "humorous", "hypercorrect", "phoneme", "historical", "historic",
    ]

    /// D-361: the words of D-140 that skip a pronunciation when its note uses them.
    ///
    /// They are in small letters, as a note writes them: "nonstandard, often stigmatized"
    /// (*library*), "hypercorrection" (*coupon*). A note naming only a US region stays a usage
    /// (D-218).
    internal static let skippedNoteWords: Set<String> = [
        "obsolete", "archaic", "dated", "proscribed", "nonstandard", "non-standard", "dialectal",
        "regional", "humorous", "hypercorrect", "hypercorrection",
    ]

    /// D-361: the phrase of D-140 that skips a pronunciation when its note uses it, in small
    /// letters.
    internal static let skippedNotePhrase = "early modern english"

    /// D-140: the qualifiers that neither name an accent nor skip a pronunciation.
    internal static let neutral: Set<String> = [
        "abbreviation", "adjective", "also", "alternative", "Anglicised", "attributive",
        "before-vowel", "colloquial", "common", "comparative", "concrete", "contemporary",
        "contracted", "derived", "emphatic", "English", "especially", "formal",
        "general", "in-compounds", "in-plural", "informal", "intensifier", "Internet",
        "interrogative", "intransitive", "ironic", "Leet", "letter", "literary", "mainly",
        "material", "modern", "Modern", "name", "negative", "noun",
        "offensive", "often", "past", "person", "place", "plural", "poetic",
        "positive", "possibly", "predicative", "present", "pronunciation-spelling", "proper-noun",
        "rare", "reduced", "reduplication", "sentence-final", "singular", "sometimes", "standard",
        "stressed", "superlative", "surname", "syncope", "traditional", "Traditional", "transitive",
        "uncommon", "unstressed", "unstressed-before-j", "uppercase", "usually", "variant", "verb",
        "vernacular", "vulgar",
    ]

    /// D-142: the tags of a pronunciation that limit it to one part of speech, with that part
    /// of speech as Wiktionary names it.
    internal static let partOfSpeechTags: [String: String] = [
        "noun": "noun", "verb": "verb", "adjective": "adj", "adverb": "adv",
    ]

    /// D-142: the tags of a pronunciation that give a verb form's tag.
    internal static let formTags: [String: PronunciationTag] = [
        "past": .past, "present": .present,
    ]

    /// D-142: Wiktionary's parts of speech that give a tag (P-ENT-3).
    internal static let partsOfSpeech: [String: PronunciationTag] = [
        "noun": .noun, "verb": .verb, "adj": .adjective, "adv": .adverb, "pron": .pronoun,
        "prep": .preposition, "conj": .conjunction, "intj": .interjection, "num": .numeral,
        "det": .determiner, "article": .determiner,
    ]

    /// D-142: the parts of speech of affix entries, which are skipped.
    internal static let affixes: Set<String> = [
        "prefix", "suffix", "infix", "interfix", "circumfix",
    ]

    /// The part of speech of a proper noun (`05` §3, D-144).
    internal static let properNoun = "name"

    /// D-144: the words in a sense's category that mark a given name or a surname.
    internal static let personalNameCategories = ["given names", "surnames"]

    /// D-475: what the category of a foreign name's rendering holds, such as "Chinese renderings
    /// of Japanese surnames".
    internal static let rendering = "renderings of"

    /// D-475: the codes of the extract's languages that nobody grows up with any more, or that
    /// were made up, whose names are no native form.
    ///
    /// The codes with a hyphen are Wiktionary's own, for languages without an ISO code; those of
    /// reconstructed languages are known by their end (`WiktionaryLanguage.isLiving`).
    internal static let notLiving: Set<String> = [
        "ae", "akk", "ang", "arc", "axm", "chg", "cmg", "cop", "cu", "dlm", "dum", "egy", "enm",
        "eo", "ett", "fos", "frm", "fro", "gmh", "gmy", "goh", "got", "grc", "ia", "ie", "io",
        "kaw", "la", "mga", "mul", "nci", "non", "nrc", "odt", "oge", "onw", "orv", "osc", "osp",
        "osx", "ota", "otk", "oui", "owl", "pal", "peo", "pgd", "pgl", "phn", "pox", "pra", "pro",
        "sa", "sga", "spx", "syc", "tpw", "txb", "txh", "uby", "uga", "vo", "wlm", "xag", "xbc",
        "xcl", "xdc", "xga", "xlc", "xld", "xln", "xlp", "xlu", "xly", "xmr", "xng", "xpg", "xpi",
        "xpr", "xpu", "xvn", "yol",
        "cel-gau", "crp-cpr", "dra-okn", "dra-ote", "egx-dem", "gmq-osw", "gmw-fin", "gmw-jdt",
        "inc-mas", "inc-obn", "inc-ogu", "mis-phi", "pra-niy", "roa-ole", "roa-opt", "sai-cnr",
        "trk-oat", "xme-old", "zle-ono", "zle-ort", "zls-chs", "zlw-ocs", "zlw-opl", "zlw-osk",
        "zlw-slv",
    ]

    /// D-148: the "borrowed from" templates.
    internal static let borrowingTemplates: Set<String> = [
        "bor", "bor+", "lbor", "slbor", "obor", "ubor",
    ]

    /// D-148: the templates that write links with a relation keyword.
    internal static let linkTemplates: Set<String> = ["etymon", "ety"]

    /// D-148: the relation keywords of a borrowing in those templates.
    internal static let borrowingKeywords: Set<String> = [
        ":bor", ":lbor", ":slbor", ":obor", ":ubor",
    ]

    /// D-148: the argument of a template that names the source language.
    internal static let languageArgument = "2"

    /// D-148: the argument of a borrowing template that names the source word.
    internal static let wordArgument = "3"

    /// R2-29, D-148: the first argument of a link template that may hold a relation keyword;
    /// the argument after a borrowing keyword, wherever it stands, holds "language:word"
    /// (`{{etymon|en|:inh|…|:bor|fr:instant}}`).
    internal static let firstKeywordArgument = 2

    /// D-148: the argument of a borrowing template that gives the source word's romanization.
    internal static let romanizationArgument = "tr"

    /// D-148: the inline modifier that gives a romanization in a link template.
    internal static let romanizationModifier = "<tr:"

    /// D-148: the number of a word's first etymology.
    internal static let firstEtymology = 1
}
