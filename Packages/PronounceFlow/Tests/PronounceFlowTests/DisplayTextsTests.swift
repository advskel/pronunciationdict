import Foundation
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the texts the screens show (REQ-UI-4, P-ENT-2, D-130).
///
/// With no String Catalog loaded, each text reads as its key, which is its English text. So the
/// tests also read the app's String Catalog, `App/Localizable.xcstrings`, and fail when a key the
/// screen uses is missing there or its English text differs (R2-14).
internal struct DisplayTextsTests {
    /// The app's String Catalog, found from this file's place in the repository.
    private static let catalogURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("App/Localizable.xcstrings")

    /// The placeholder for an argument in a key of the catalog.
    private static let argumentMark = "%@"

    /// Reads a key's English text from the app's String Catalog.
    ///
    /// - Parameter key: The key.
    /// - Returns: Its English text, or nil when the catalog lacks the key or its English text.
    /// - Throws: An error if the catalog cannot be read.
    internal static func catalogText(_ key: String) throws -> String? {
        let catalog = try JSONDecoder().decode(
            StringCatalog.self, from: Data(contentsOf: catalogURL))
        // The keys are written in the catalog's source language, English.
        return catalog.strings[key]?.localizations[catalog.sourceLanguage]?.stringUnit.value
    }

    /// The English text the app shows for a text of the screen, read from the catalog.
    ///
    /// - Parameter resource: The text, as `DisplayTexts` gives it.
    /// - Returns: The catalog's English text for its key, or nil when the catalog lacks it.
    /// - Throws: An error if the catalog cannot be read.
    internal static func shown(_ resource: LocalizedStringResource) throws -> String? {
        try catalogText(resource.key)
    }

    /// Fills a pattern of the catalog with its arguments, as the app does.
    ///
    /// - Parameters:
    ///   - key: The pattern's key.
    ///   - arguments: The text for each argument, in order.
    /// - Returns: The filled text, or nil when the catalog lacks the pattern.
    /// - Throws: An error if the catalog cannot be read.
    internal static func filled(_ key: String, _ arguments: String...) throws -> String? {
        guard let pattern = try catalogText(key) else {
            return nil
        }
        var parts = pattern.components(separatedBy: argumentMark)
        for (index, argument) in arguments.enumerated() where index + 1 < parts.count {
            parts[index] += argument
        }
        return parts.joined()
    }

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
            americanIPA: nil,
            language: language,
            note: nil,
            sources: [],
            sourceNames: sourceNames,
            references: [],
            flags: []
        )
    }

    @Test
    internal func `P-ENT-2 only a label that tells something shows (D-431)`() throws {
        for (label, text) in [(PronunciationLabel.local, "Local"), (.own, "Own pronunciation")] {
            #expect(DisplayTexts.label(of: Self.pronunciation(label)) == text)
            #expect(try Self.catalogText(text) == text)
        }
        let hidden: [PronunciationLabel] = [.common, .also, .american, .derived, .aiAnswer, .guess]
        for label in hidden {
            #expect(DisplayTexts.label(of: Self.pronunciation(label)) == nil)
            #expect(DisplayTexts.aside(of: Self.pronunciation(label)) == nil)
        }
    }

    @Test
    internal func `REQ-UI-12 a warning says what the answer is (D-431)`() throws {
        let warning = { (label: PronunciationLabel) in
            try Self.shown(DisplayTexts.text(of: .mayBeWrong, on: Self.pronunciation(label)))
        }
        #expect(try warning(.aiAnswer) == "AI answer, may be wrong")
        #expect(
            try warning(.guess)
                == "Not in the dictionary. This pronunciation is an AI guess and may be wrong.")
        let italian = Self.pronunciation(.original, try #require(LanguageTag("it")))
        #expect(
            try Self.shown(DisplayTexts.text(of: .mayBeWrong, on: italian)) == "May be wrong")
        #expect(
            try Self.shown(DisplayTexts.text(of: .checked, on: Self.pronunciation(.common)))
                == "Checked")
    }

    @Test
    internal func `D-129 an original label names its language (R1-26)`() throws {
        let italian = try #require(LanguageTag("it"))
        #expect(
            DisplayTexts.label(of: Self.pronunciation(.original, italian)) == "Italian (original)")
        #expect(try Self.filled("%@ (original)", "Italian") == "Italian (original)")
        let unknown = try #require(LanguageTag("xyz"))
        #expect(DisplayTexts.label(of: Self.pronunciation(.original, unknown)) == "xyz (original)")
    }

    @Test(arguments: [
        (EntryKind.word, "Word"), (.name, "Name"), (.place, "Place"), (.person, "Person"),
        (.organization, "Organization"), (.topic, "Topic"), (.brand, "Brand"),
        (.fiction, "Fiction"), (.myth, "Myth / Religion"), (.title, "Title"),
        (.medicine, "Medicine"), (.science, "Science"), (.language, "Language / People"),
    ])
    internal func `D-130 each kind has its name (R1-28)`(_ kind: EntryKind, _ text: String) throws {
        #expect(DisplayTexts.kindName(of: kind) == text)
        #expect(try Self.catalogText(text) == text)
    }

    @Test
    internal func `REQ-A11Y-1 a kind's name is said without its slash (D-440)`() throws {
        for kind in EntryKind.allCases {
            let line = KindMeanings(kind: kind, meanings: [CardMeaning(kind: kind)])
            let spoken = DisplayTexts.spokenHead(of: line)
            #expect(!spoken.contains("/"), "\(spoken)")
            #expect(try Self.catalogText(spoken) == spoken)
        }
        let people = KindMeanings(
            kind: .language, meanings: [CardMeaning(kind: .language, detail: "Peoples")])
        #expect(DisplayTexts.tag(of: people) == "Language / People")
        #expect(DisplayTexts.spokenLine(of: people) == "Language or people, Peoples")
        #expect(
            DisplayTexts.spokenListButton(for: people, isOpen: true)
                == "Show less, Language or people")
    }

    @Test
    internal func `D-130 source names are joined by commas (R1-25)`() throws {
        #expect(try Self.filled("%@, %@", "AmEPD", "CMUdict") == "AmEPD, CMUdict")
        let three = Self.pronunciation(.common, sourceNames: ["Misaki (gold)", "AmEPD", "CMUdict"])
        #expect(DisplayTexts.sourceLine(of: three) == "Misaki (gold), AmEPD, CMUdict")
        let one = Self.pronunciation(.common, sourceNames: ["Wikipedia"])
        #expect(DisplayTexts.sourceLine(of: one) == "Wikipedia")
    }

    @Test
    internal func `D-378 the source line says Source or Sources, with no link without an article`()
        throws
    {
        let three = Self.pronunciation(.common, sourceNames: ["Misaki (gold)", "AmEPD", "CMUdict"])
        let line = DisplayTexts.sourceLabel(of: three)
        #expect(String(line.characters) == "Sources: Misaki (gold), AmEPD, CMUdict")
        #expect(line.runs.allSatisfy { $0.link == nil })
        let one = Self.pronunciation(.common, sourceNames: ["Wikipedia"])
        #expect(String(DisplayTexts.sourceLabel(of: one).characters) == "Source: Wikipedia")
        #expect(try Self.filled("Source: %@", "CMUdict") == "Source: CMUdict")
        #expect(try Self.filled("Sources: %@", "AmEPD, CMUdict") == "Sources: AmEPD, CMUdict")
        // REQ-SEC-4: a name is placed as it is, never read as Markdown.
        let markdown = Self.pronunciation(.common, sourceNames: ["*x* [y](z)"])
        #expect(String(DisplayTexts.sourceLabel(of: markdown).characters) == "Source: *x* [y](z)")
    }

    @Test
    internal func `REQ-UI-11 the IPA stands between slashes`() throws {
        #expect(DisplayTexts.slashed("ˈpibədi") == "/ˈpibədi/")
        #expect(try Self.filled("/%@/", "ˈpibədi") == "/ˈpibədi/")
        #expect(DisplayTexts.ipa(of: Self.pronunciation(.common)) == "/ɹoʊz/")
    }

    @Test
    internal func `D-168 an original-language IPA has no slashes`() throws {
        let italian = try #require(LanguageTag("it"))
        #expect(DisplayTexts.ipa(of: Self.pronunciation(.original, italian)) == "ɹoʊz")
    }

    @Test
    internal func `D-378 the name Wikipedia links to the article at its address (D-159)`() throws {
        let wikipedia = SourceCode(rawValue: "wikipedia")
        let pronunciation = CardPronunciation(
            label: .common,
            ipa: "ˈpibədi",
            respelling: nil,
            americanIPA: nil,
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
        // D-378: the name Wikipedia in the source line links to the article; no other name does.
        let line = DisplayTexts.sourceLabel(of: pronunciation)
        #expect(String(line.characters) == "Sources: Wikipedia, CMUdict")
        let links = line.runs.compactMap { run in
            run.link.map { (String(line[run.range].characters), $0) }
        }
        #expect(links.map(\.0) == ["Wikipedia"])
        #expect(links.map(\.1) == [article.url])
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
    internal func `REQ-UI-24 the Debug line gives the search's time and the key list's`() throws {
        let loading = SuggestionTimes(search: .microseconds(1_300), listLoad: nil, listBytes: nil)
        #expect(DisplayTexts.suggestionLine(of: loading) == "Search 1.3 ms; key list loading")
        #expect(
            try Self.filled("Search %@ ms; key list loading", "1.3")
                == "Search 1.3 ms; key list loading")
        let loaded = SuggestionTimes(
            search: .milliseconds(2), listLoad: .milliseconds(176), listBytes: 11_321_184)
        #expect(
            DisplayTexts.suggestionLine(of: loaded) == "Search 2.0 ms; key list 176.0 ms, 11.3 MB")
        #expect(
            try Self.filled("Search %@ ms; key list %@ ms, %@ MB", "2.0", "176.0", "11.3")
                == "Search 2.0 ms; key list 176.0 ms, 11.3 MB")
    }

    @Test
    internal func `D-130 the screen's texts are the spec's and in the catalog (R2-14)`() throws {
        #expect(try Self.shown(DisplayTexts.placeholder) == "Word or name")
        #expect(
            try Self.shown(DisplayTexts.hint) == "Type a word or a name, then tap Search.")
        #expect(try Self.shown(DisplayTexts.nothingFound) == "No pronunciation found")
        #expect(
            try Self.shown(DisplayTexts.message(for: .missingOrDamaged))
                == "The dictionary is missing or damaged. Reinstall the app.")
        #expect(
            try Self.shown(DisplayTexts.message(for: .tooNew))
                == "This dictionary is too new for this version of the app. Update the app.")
    }

    @Test
    internal func `REQ-UI-15 Did you mean has its text`() throws {
        #expect(try Self.shown(DisplayTexts.didYouMean) == "Did you mean")
    }
}
