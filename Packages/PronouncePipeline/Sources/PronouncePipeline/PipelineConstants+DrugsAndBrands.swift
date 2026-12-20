import PronounceKit

/// The lists of drugs and brands that `gaps` reads (D-386).
extension PipelineConstants {
    /// The source code of the FDA's list of approved drugs, Drugs@FDA (D-386).
    internal static let drugsAtFDA = SourceCode(rawValue: "drugs_at_fda")

    /// The source code of Wikidata's brands and businesses (D-386).
    internal static let wikidataBrands = SourceCode(rawValue: "wikidata_brands")

    /// D-386: the member of the Drugs@FDA archive that lists each product.
    internal static let drugProductsMember = "Products.txt"

    /// D-386: the column of a product's name, its brand or, for a generic, its ingredients.
    internal static let drugNameColumn = "DrugName"

    /// D-386: the column of a product's active ingredients.
    internal static let drugIngredientColumn = "ActiveIngredient"

    /// D-386: the fewest letters of a drug word; shorter runs are abbreviations or doses.
    internal static let drugWordFewestLetters = 4

    /// D-386: the letters of a biosimilar's suffix after a hyphen, as in adalimumab-aaty, which
    /// is dropped.
    internal static let biosimilarSuffixLetters = 4

    /// D-386: the most words a brand's name may have once its legal words are dropped.
    internal static let brandMostWords = 3

    /// D-386: the word a brand's name may begin with, which is dropped ("The Coca-Cola
    /// Company").
    internal static let brandLeadingWord = "the"

    /// D-386: the legal and corporate words a brand's name may end with, which are dropped, in
    /// small letters and without a trailing comma.
    internal static let brandLegalWords: Set<String> = [
        "ab", "ag", "asa", "b.v.", "bv", "co", "co.", "company", "corp", "corp.", "corporation",
        "gmbh", "group", "holding", "holdings", "inc", "inc.", "kg", "limited", "llc", "ltd",
        "ltd.", "n.v.", "nv", "oyj", "plc", "s.a.", "s.p.a.", "sa", "se", "spa",
    ]

    /// D-386: the marks a brand's name may hold besides letters and spaces.
    internal static let brandMarks: Set<Character> = ["'", "\u{2019}", "-", ".", "&"]
}
