/// What a line of a reference's table says, by its first field (REQ-EVAL-7).
///
/// A table is text: each line a directive's name and its values, separated by tabs, so that a
/// value may begin or end with a space; an empty line or one that starts with # says nothing.
internal enum ReferenceDirective: String, CaseIterable, Sendable {
    /// What stands in a headword between the spelling whose sounds the row gives and what tells
    /// which person or place it is about.
    case about = "about"

    /// A word that stands between two forms.
    case between = "between"

    /// Text after which the rest of a group is no pronunciation.
    case cut = "cut"

    /// A stress mark that is primary or secondary by the word's place in a phrase: read as
    /// primary when it is the form's last stress mark, and as secondary otherwise.
    case either = "either"

    /// The reference's file name.
    case file = "file"

    /// A word or words after which the rest of a segment is another country's or no standard
    /// form.
    case foreign = "foreign"

    /// What separates a row's groups, one for each use.
    case groups = "groups"

    /// A mark that says nothing about the sound.
    case ignore = "ignore"

    /// A group's label in parentheses at its end, and its `ReferenceLabel` code.
    case label = "label"

    /// The two marks around an optional part.
    case optional = "optional"

    /// The mark at the end of a form where the rest is left out.
    case partial = "partial"

    /// `first` or `second`.
    case place = "place"

    /// The mark of primary stress.
    case primary = "primary"

    /// Shorthand that makes a form unreadable.
    case reject = "reject"

    /// The mark of secondary stress.
    case secondary = "secondary"

    /// What separates a group's segments.
    case segments = "segments"

    /// A word that makes a form no pronunciation, such as one that says when it is used.
    case skip = "skip"

    /// A phoneme that is a syllable by itself between consonants or at a word's end.
    case syllabic = "syllabic"

    /// The mark between syllables, by which a partial form is completed; without it, partial
    /// forms are left out.
    case syllables = "syllables"

    /// A symbol and its phonemes, separated by spaces.
    case symbol = "symbol"

    /// What separates the forms of a segment.
    case variants = "variants"

    /// `apart` when a phrase's words are separated by spaces, so that a form with fewer words
    /// than its headword is only part of it.
    case wordSpacing = "words"

    /// How many values a line of the directive has.
    internal var valueCount: Int {
        switch self {
        case .label, .optional, .symbol:
            1 + 1

        default:
            1
        }
    }

    /// Whether a table must have the directive.
    internal var isNeeded: Bool { [.file, .place, .primary, .symbol].contains(self) }
}
