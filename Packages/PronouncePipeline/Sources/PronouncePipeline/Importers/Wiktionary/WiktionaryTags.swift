import PronounceKit

/// The fixed names and lists of the kaikki.org extract that the Wiktionary importer reads (`05`
/// §3, D-139 to D-144, D-148), each cited by its decision.
///
/// The tag lists classify every tag that the pronunciations of the dump of October 1, 2026
/// carry; a tag in none of them rejects its pronunciation, so a new dump cannot slip one
/// through (REQ-IMP-2).
internal enum WiktionaryTags {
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
        "Guangzhou", "Hawaii", "Hiberno-English", "Hong-Kong", "India", "Inland-Northern-American",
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
        "Spanish", "Sri-Lanka", "Standard", "Standard-Tagalog", "Tasmania", "Tasmanian", "Texas",
        "UK", "Ulster", "Virginia", "Wales", "Wearside", "Welsh-English", "West", "West-Country",
        "West-Midlands", "Western", "Yiddish-influenced", "Yorkshire", "imitating",
    ]

    /// The qualifiers that skip a pronunciation (D-140).
    ///
    /// "Early" marks Early Modern English, and "historical" and "historic" are read as "dated".
    internal static let skipped: Set<String> = [
        "obsolete", "archaic", "dated", "Early", "proscribed", "nonstandard", "dialectal",
        "regional", "humorous", "hypercorrect", "phoneme", "historical", "historic",
    ]

    /// D-140: the qualifiers that neither name an accent nor skip a pronunciation.
    internal static let neutral: Set<String> = [
        "abbreviation", "adjective", "also", "alternative", "Anglicised", "attributive",
        "before-vowel", "colloquial", "common", "comparative", "concrete", "contemporary",
        "contracted", "cot-caught-merger", "derived", "emphatic", "English", "especially", "formal",
        "general", "in-compounds", "in-plural", "informal", "intensifier", "Internet",
        "interrogative", "intransitive", "ironic", "Leet", "letter", "literary", "mainly",
        "Mary-marry-merry-merger", "material", "modern", "Modern", "name", "negative", "noun",
        "offensive", "often", "past", "person", "pin-pen-merger", "place", "plural", "poetic",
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

    /// D-148: the argument of a borrowing template that names the source word, and of a link
    /// template that holds "language:word".
    internal static let wordArgument = "3"

    /// D-148: the argument of a borrowing template that gives the source word's romanization.
    internal static let romanizationArgument = "tr"

    /// D-148: the inline modifier that gives a romanization in a link template.
    internal static let romanizationModifier = "<tr:"

    /// D-148: the number of a word's first etymology.
    internal static let firstEtymology = 1
}
