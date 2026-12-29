import Testing

@testable import PronouncePipeline

/// Tests of the letters of a name that goes into a list (R8-32).
internal struct NameLettersTests {
    @Test(arguments: [
        // Greek and Cyrillic letters that look Latin, in a name with Latin letters.
        ("\u{0391}rda G\u{00FC}ler", "Arda G\u{00FC}ler"),
        ("Rzagulu Najaf\u{043E}v", "Rzagulu Najafov"),
        ("Aarne Micha\u{0451}l Tallgren", "Aarne Micha\u{00EB}l Tallgren"),
        ("Ambros\u{0435}", "Ambrose"),
        // Composed.
        ("Ro\u{0308}mler", "R\u{00F6}mler"), ("Bodurog\u{0306}lu", "Boduro\u{011F}lu"),
        // Left as they are: ASCII, and a name with no Latin letter.
        ("Arda Guler", "Arda Guler"),
        ("\u{041E}\u{0432}\u{0441}\u{0435}\u{0439}", "\u{041E}\u{0432}\u{0441}\u{0435}\u{0439}"),
    ])
    internal func `REQ-GEN-15 a name is composed and a look-alike letter is made Latin`(
        name: String, prepared: String
    ) {
        #expect(NameLetters.prepared(name) == prepared)
        #expect(
            NameLetters.prepared(name).unicodeScalars.map(\.value)
                == prepared.unicodeScalars.map(\.value))
    }

    @Test(arguments: [
        ("Arda G\u{00FC}ler", true), ("\u{018F}hm\u{0259}d", true), ("Hawai\u{02BB}i", true),
        ("Ali\u{02BF}", true), ("Ya\u{02BC}qub", true), ("O\u{02B9}zbek", true),
        ("Name in kannada -\u{0CA4}\u{0CBE}\u{0CB0}", false),
        ("\u{0418}\u{0432}\u{0430}\u{043D}", false),
        ("Arda \u{03B2}", false), ("Jos\u{00E9} \u{4E2D}", false),
    ])
    internal func `REQ-GEN-15 a letter of another script than Latin leaves the name out`(
        name: String, isLatin: Bool
    ) {
        #expect(NameLetters.isLatin(name) == isLatin)
    }

    @Test(arguments: [
        ("Arda G\u{00FC}ler", true), ("Name in kannada -\u{0CA4}\u{0CBE}\u{0CB0}", false),
        ("\u{0391}rda G\u{00FC}ler", false), ("Hawai\u{02BB}i Kai", true),
    ])
    internal func `REQ-GEN-14 a well-known person's label must be in Latin letters alone`(
        label: String, isAskable: Bool
    ) {
        #expect(KnownPeople.isAskable(label) == isAskable)
    }

    @Test(arguments: [
        ("Aliyeva/Alieva", true, true), ("Category:Ki Daophet", true, true),
        ("Wang?Fu", true, true), ("Bagdasari(yan)", true, true),
        // A well-known person's label may have a comma or a nickname in quotes.
        ("Charlene, Princess of Monaco", true, false), ("Pasha\"@en", true, false),
        ("a_b", true, false), ("a^b", true, false),
        ("J:son", false, false), ("Bj\u{00F6}rn J:son Lindh", false, false),
        ("O'Brien", false, false), ("Al-Sabah", false, false), ("St. John", false, false),
    ])
    internal func `REQ-GEN-14 REQ-GEN-15 a title or a list of names is no name (D-521)`(
        text: String, isNoName: Bool, isTitle: Bool
    ) {
        #expect(NameLetters.isNoName(text) == isNoName)
        #expect(NameLetters.isTitle(text) == isTitle)
    }

    @Test
    internal func `REQ-GEN-15 a library's ties are left out of a name (D-521)`() {
        #expect(NameLetters.prepared("Li\u{FE20}u\u{FE21}ben") == "Liuben")
    }
}
