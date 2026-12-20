import PronounceKit

/// The Debug-only Speech check's words: the 20 of table 6.1, then the examples of table 8.2, then
/// two words whose speech form has a dot inside a syllable, so that REQ-UI-21's test can be
/// repeated after an iOS update and the owner's ear can judge that dot (REQ-UI-31, D-341,
/// D-366).
public enum SpeechCheck {
    /// Each word's spelling and its IPA as stored (`06` table 6.1, `03` tables 8.2 and 8.1).
    private static let rows: [(spelling: String, ipa: String)] = [
        ("Peabody", "ˈpibədi"),
        ("Worcester", "ˈwʊstɚ"),
        ("Leominster", "ˈlɛmɪnstɚ"),
        ("Billerica", "bɪlˈɹɪkə"),
        ("Koch", "kɑtʃ"),
        ("drawing", "ˈdɹɔ.ɪŋ"),
        ("courtship", "ˈkɔɹt.ʃɪp"),
        ("pho", "fʌ"),
        ("Houston", "ˈhaʊstən"),
        ("Yarmouth", "ˈjɑɹməθ"),
        ("Cairo", "ˈkɛɹoʊ"),
        ("Saoirse", "ˈsɪɹʃə"),
        ("Missouri", "mɪˈzʊɹə"),
        ("Versailles", "vɚˈseɪlz"),
        ("Southwark", "ˈsʌðɚk"),
        ("La Jolla", "lə ˈhɔɪə"),
        ("Mount Desert", "ˌmaʊnt dɪˈzɝt"),
        ("Baton Rouge", "ˌbætən ˈɹuʒ"),
        ("Guyana", "ɡaɪˈænə"),
        ("Beijing", "beɪˈdʒɪŋ"),
        ("Wilkes-Barre", "ˈwɪlksbɛɹi"),
        ("Aix-en-Provence", "ˌeɪks ɑn pɹoʊˈvɑns"),
        ("Fond du Lac", "ˈfɑndəlæk"),
        ("Grand Prix", "ɡɹænˈpɹi"),
        ("etc.", "ɪt ˈsɛtɹə"),
        // D-366 (p): the dictionary's own pronunciations, whose t and ʃ stand apart (the
        // persons named Deutsch, and the word Weltschmerz), so a dot falls inside a syllable.
        ("Deutsch", "dɔɪt.ʃ"),
        ("Weltschmerz", "ˈvɛlt.ʃˌmɛɹts"),
    ]

    /// The words, in order, each with its pronunciation in the stored form.
    public static var items: [SpeechCheckItem] {
        rows.compactMap { row in
            (try? AmericanIPA(row.ipa)).map { SpeechCheckItem(spelling: row.spelling, ipa: $0) }
        }
    }
}
