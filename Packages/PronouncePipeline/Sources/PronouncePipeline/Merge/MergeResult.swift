import PronounceStore

/// What the merge makes: the entries with their places and keys, and the search-key rows, as
/// the dictionary writer takes them (`04` §3, `05` §4, §5), and what the report says of it.
internal struct MergeResult: Sendable, Hashable {
    /// The entries, in `sort` order (REQ-IDX-3).
    internal var entries: [IndexedEntry]

    /// One row for each distinct key, in key order (REQ-DB-5).
    internal var searchKeys: [SearchKeyRow]

    /// What was merged in batches and is in a file of rare names instead of the entries
    /// (REQ-DB-11).
    internal var rare = RareTotals()

    /// How many original-language pronunciations were left out because their entry has no
    /// American pronunciation (A-8, D-150).
    internal var originalsLeftOut = 0

    /// The native forms left out (REQ-MRG-13).
    internal var nativesLeftOut = NativeCounts()

    /// The entries whose spelling got an accent or lost one at the end (REQ-MRG-8, D-508, D-512).
    internal var accents: [AccentChange] = []

    /// What the step of the pinyin table did (REQ-MRG-14).
    internal var pinyin = PinyinCounts()

    /// What each row of the drop list removed (REQ-MRG-10, REQ-OUT-2).
    internal var dropped: [DroppedPronunciation] = []

    /// How many entries are words in capitals only that stand apart from the small-letter word
    /// (D-189).
    internal var capitalsApart = 0

    /// How many entries are accented spellings that stand apart from the plain one (D-227).
    internal var accentsApart = 0

    /// How many AI place answers were left out because a place record from another source has
    /// their context (D-352).
    internal var generatedPlacesLeftOut = 0

    /// How many AI answers were left out because nobody ever wrote the name (D-521).
    internal var unwrittenNamesLeftOut = 0

    /// How many possessives were left out because the lookup answers them (REQ-MRG-11, D-400).
    internal var possessivesLeftOut = 0

    /// The spellings of the entries left out because they are only misspellings (REQ-MRG-17).
    internal var misspellings: [String] = []

    /// How many words that stand only inside longer names got an entry (REQ-MRG-12, D-401).
    internal var innerWords = 0

    /// What the category pass is still to be asked, the most popular first (REQ-CAT-3).
    internal var questions: [CategoryQuestion] = []

    /// The lines of known kind that may be hidden among the questions (REQ-CAT-6).
    internal var controls: [CategoryControl] = []

    /// What the category step counted (REQ-CAT-8).
    internal var categoryCounts = CategoryCounts()

    /// What the review's step did, and what it is still to be asked (REQ-REV-1, REQ-OUT-2).
    internal var review = SenseOutcome()

    /// What the check of the AI's descriptions did, and the corrections to be asked of a second
    /// reviewer (REQ-REV-10, REQ-REV-12).
    internal var descriptions = DescriptionOutcome()

    /// What the review's last step did, and what is still to be asked (REQ-REV-5 to -14).
    internal var spellings = ReviewOutcome()

    /// What is still to be asked of Wikidata's native spellings (REQ-REV-16).
    internal var natives = NativeReview()
}
