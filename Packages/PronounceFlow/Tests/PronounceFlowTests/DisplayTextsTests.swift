import Foundation
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the texts the screens show (REQ-UI-4, P-ENT-2, D-130).
///
/// With no String Catalog loaded, each text reads as its key, which is its English text.
internal struct DisplayTextsTests {
    /// A card pronunciation with a label and a language, for its label's text.
    ///
    /// - Parameters:
    ///   - label: The label.
    ///   - language: The language.
    ///   - sourceNames: The sources' names.
    /// - Returns: The pronunciation.
    private static func pronunciation(
        _ label: PronunciationLabel,
        _ language: LanguageTag = .americanEnglish,
        sourceNames: [String] = []
    ) -> CardPronunciation {
        CardPronunciation(
            label: label,
            ipa: "ɹoʊz",
            respelling: nil,
            language: language,
            note: nil,
            sources: [],
            sourceNames: sourceNames,
            references: [],
            flags: []
        )
    }

    /// A card with kinds and a context, for its kind line.
    ///
    /// - Parameters:
    ///   - kinds: The kinds.
    ///   - context: The context.
    /// - Returns: The card.
    private static func card(_ kinds: [EntryKind], context: String = "") -> EntryCard {
        EntryCard(
            position: 0,
            spelling: "Rose",
            kinds: kinds,
            context: context,
            detail: nil,
            pronunciations: []
        )
    }

    @Test(arguments: [
        (PronunciationLabel.common, "Common US"), (.also, "Also heard"), (.local, "Local"),
        (.own, "Own pronunciation"), (.american, "American English"), (.derived, "From its parts"),
        (.aiAnswer, "AI answer"), (.guess, "On-phone guess"),
    ])
    internal func `P-ENT-2 each label has its text (R1-28)`(
        _ label: PronunciationLabel, _ text: String
    ) {
        #expect(DisplayTexts.label(of: Self.pronunciation(label)) == text)
    }

    @Test
    internal func `D-129 an original label names its language (R1-26)`() throws {
        let italian = try #require(LanguageTag("it"))
        #expect(
            DisplayTexts.label(of: Self.pronunciation(.original, italian)) == "Italian (original)")
        let unknown = try #require(LanguageTag("xyz"))
        #expect(DisplayTexts.label(of: Self.pronunciation(.original, unknown)) == "xyz (original)")
    }

    @Test(arguments: [
        (EntryKind.word, "Word"), (.name, "Name"), (.place, "Place"), (.person, "Person"),
        (.organization, "Organization"), (.topic, "Topic"),
    ])
    internal func `D-130 each kind has its name (R1-28)`(_ kind: EntryKind, _ text: String) {
        #expect(DisplayTexts.kindLine(of: Self.card([kind])) == text)
    }

    @Test
    internal func `REQ-UI-10 the kind line joins the kinds and the context`() {
        let place = Self.card([.place], context: "Peabody, Massachusetts")
        #expect(DisplayTexts.kindLine(of: place) == "Place · Peabody, Massachusetts")
        #expect(DisplayTexts.kindLine(of: Self.card([.word, .name])) == "Word · Name")
    }

    @Test
    internal func `D-130 source names are joined by commas (R1-25)`() {
        let three = Self.pronunciation(.common, sourceNames: ["Misaki (gold)", "AmEPD", "CMUdict"])
        #expect(DisplayTexts.sourceLine(of: three) == "Misaki (gold), AmEPD, CMUdict")
        let one = Self.pronunciation(.common, sourceNames: ["Wikipedia"])
        #expect(DisplayTexts.sourceLine(of: one) == "Wikipedia")
    }

    @Test
    internal func `REQ-UI-11 the IPA stands between slashes`() {
        #expect(DisplayTexts.slashed("ˈpibədi") == "/ˈpibədi/")
        #expect(DisplayTexts.ipa(of: Self.pronunciation(.common)) == "/ɹoʊz/")
    }

    @Test
    internal func `D-168 an original-language IPA has no slashes`() throws {
        let italian = try #require(LanguageTag("it"))
        #expect(DisplayTexts.ipa(of: Self.pronunciation(.original, italian)) == "ɹoʊz")
    }

    @Test
    internal func `D-159 each Wikipedia article gives a line and an address`() throws {
        let wikipedia = SourceCode(rawValue: "wikipedia")
        let pronunciation = CardPronunciation(
            label: .common,
            ipa: "ˈpibədi",
            respelling: nil,
            language: .americanEnglish,
            note: nil,
            sources: [wikipedia, SourceCode(rawValue: "cmudict")],
            sourceNames: ["Wikipedia", "CMUdict"],
            references: [
                SourceReference(source: wikipedia, text: "Peabody, Massachusetts"),
                SourceReference(source: SourceCode(rawValue: "cmudict"), text: "x"),
            ],
            flags: []
        )
        let articles = pronunciation.wikipediaArticles
        #expect(articles.map(\.title) == ["Peabody, Massachusetts"])
        let article = try #require(articles.first)
        #expect(
            DisplayTexts.articleLine(of: article) == "Wikipedia article: Peabody, Massachusetts")
        #expect(
            article.url?.absoluteString == "https://en.wikipedia.org/wiki/Peabody,_Massachusetts")
        let odd = WikipediaArticle(title: "C++ (programming language)? #1 100%; Kauaʻi")
        #expect(
            odd.url?.absoluteString
                == "https://en.wikipedia.org/wiki/C++_(programming_language)%3F_%231_100%25%3B_"
                + "Kaua%CA%BBi")
        #expect(
            WikipediaArticle(title: "AC/DC").url?.absoluteString
                == "https://en.wikipedia.org/wiki/AC/DC")
    }

    @Test
    internal func `D-130 the screen's texts are the spec's`() {
        #expect(String(localized: DisplayTexts.placeholder) == "Word or name")
        #expect(
            String(localized: DisplayTexts.hint) == "Type a word or a name, then tap Search.")
        #expect(String(localized: DisplayTexts.nothingFound) == "No pronunciation found")
        #expect(String(localized: DisplayTexts.text(of: .mayBeWrong)) == "May be wrong")
        #expect(String(localized: DisplayTexts.text(of: .checked)) == "Checked")
        #expect(
            String(localized: DisplayTexts.message(for: .missingOrDamaged))
                == "The dictionary is missing or damaged. Reinstall the app.")
        #expect(
            String(localized: DisplayTexts.message(for: .tooNew))
                == "This dictionary is too new for this version of the app. Update the app.")
    }
}
