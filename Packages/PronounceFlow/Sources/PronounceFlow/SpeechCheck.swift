import PronounceKit

/// The Debug-only Speech check's words: the 20 of table 6.1, then the examples of table 8.2, so
/// that REQ-UI-21's test can be repeated after an iOS update (REQ-UI-31, D-341).
public enum SpeechCheck {
    /// Each word's spelling and its IPA as stored (`06` table 6.1, `03` table 8.2).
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
    ]

    /// The words, in order, each with its pronunciation in the stored form.
    public static var items: [SpeechCheckItem] {
        rows.compactMap { row in
            (try? AmericanIPA(row.ipa)).map { SpeechCheckItem(spelling: row.spelling, ipa: $0) }
        }
    }
}
