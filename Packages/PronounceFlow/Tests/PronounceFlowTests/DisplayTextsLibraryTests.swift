import Foundation
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the texts of recent searches, favorites, Copy and Share, Settings, and the credits
/// (`06` §2, §3, §5, D-250, D-252, D-257), against the app's String Catalog.
internal struct DisplayTextsLibraryTests {
    /// A card with no pronunciation.
    private static let emptyCard = EntryCard(
        position: 0,
        spelling: "Rose",
        names: [KindMeanings(kind: .word, meanings: [CardMeaning(kind: .word)])],
        pronunciations: []
    )

    /// A card of one pronunciation, for the copied line.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - ipa: The IPA, which gives the respelling.
    ///   - context: The context.
    ///   - flags: The marks.
    /// - Returns: The card.
    /// - Throws: `IPAError` when the IPA is not valid.
    private static func copyCard(
        _ spelling: String,
        ipa: String,
        context: String = "",
        flags: [PronunciationFlag] = []
    ) throws -> EntryCard {
        let kind: EntryKind = context.isEmpty ? .word : .place
        let meaning = CardMeaning(kind: kind, context: context)
        return EntryCard(
            position: 0,
            spelling: spelling,
            names: [KindMeanings(kind: kind, meanings: [meaning])],
            pronunciations: [
                CardPronunciation(
                    label: .common,
                    ipa: ipa,
                    respelling: RespellingConverter.respell(try AmericanIPA(ipa)),
                    americanIPA: nil,
                    language: .americanEnglish,
                    note: nil,
                    sources: [],
                    sourceNames: [],
                    references: [],
                    flags: flags
                ),
                CardPronunciation(
                    label: .also,
                    ipa: "lɪv",
                    respelling: RespellingConverter.respell(try AmericanIPA("lɪv")),
                    americanIPA: nil,
                    language: .americanEnglish,
                    note: nil,
                    sources: [],
                    sourceNames: [],
                    references: [],
                    flags: []
                ),
            ]
        )
    }

    @Test
    internal func `D-252 the copied line is the first pronunciation, with any context`() throws {
        let place = try Self.copyCard(
            "Peabody",
            ipa: "ˈpibədi",
            context: "Peabody, Massachusetts"
        )
        #expect(
            DisplayTexts.copiedLine(of: place)
                == "Peabody (Peabody, Massachusetts): /ˈpibədi/, PEE-buh-dee")
        let live = try Self.copyCard("live", ipa: "laɪv")
        #expect(DisplayTexts.copiedLine(of: live) == "live: /laɪv/, LĪV")
        let guess = try Self.copyCard(
            "delulu", ipa: "dəˈlulu", flags: [.mayBeWrong])
        #expect(
            DisplayTexts.copiedLine(of: guess) == "delulu: /dəˈlulu/, duh-LOO-loo (may be wrong)")
        // D-443: the copied line has the letters of the th of *this*, without the line under them.
        let the = try Self.copyCard("the", ipa: "ðə")
        #expect(DisplayTexts.copiedLine(of: the) == "the: /ðə/, THUH")
        #expect(DisplayTexts.copiedLine(of: Self.emptyCard) == "Rose")
        #expect(try DisplayTextsTests.filled("%@: %@", "live", "x") == "live: x")
        #expect(try DisplayTextsTests.filled("%@ (%@): %@", "a", "b", "c") == "a (b): c")
        #expect(try DisplayTextsTests.filled("%@ (may be wrong)", "a") == "a (may be wrong)")
    }

    @Test
    internal func `REQ-UI-19 an address in a credit is a link, and nothing else is`() {
        let credit = "used under the Group's license (https://example.org/licence.html), *plain*"
        let text = DisplayTexts.credit(credit)
        #expect(String(text.characters) == credit)
        let links = text.runs.compactMap { run in
            run.link.map { ($0.absoluteString, String(text[run.range].characters)) }
        }
        #expect(links.map(\.0) == ["https://example.org/licence.html"])
        #expect(links.map(\.1) == ["https://example.org/licence.html"])
        #expect(DisplayTexts.credit("edrdg.org").runs.allSatisfy { $0.link == nil })
    }

    @Test(arguments: [
        ("CC-BY-SA-4.0", "CC BY-SA 4.0"), ("Apache-2.0", "Apache License 2.0"),
        ("BSD-2-Clause", "BSD 2-Clause License"), ("CC0-1.0", "CC0 1.0 (public domain)"),
        ("Public domain (US government work)", "Public domain (US government work)"),
    ])
    internal func `D-257 each license is named in words`(_ code: String, _ name: String) throws {
        #expect(DisplayTexts.licenseName(of: code) == name)
        #expect(DisplayTexts.licenseLine(of: code) == "License: \(name)")
        #expect(try DisplayTextsTests.filled("License: %@", name) == "License: \(name)")
        if code != name {
            #expect(try DisplayTextsTests.catalogText(name) == name)
        }
    }

    @Test
    internal func `D-257 the texts of recents, favorites, settings, and credits`() throws {
        let texts: [(LocalizedStringResource, String)] = [
            (DisplayTexts.favorites, "Favorites"), (DisplayTexts.settings, "Settings"),
            (DisplayTexts.recentSearches, "Recent searches"), (DisplayTexts.clear, "Clear"),
            (DisplayTexts.delete, "Delete"), (DisplayTexts.addToFavorites, "Add to Favorites"),
            (DisplayTexts.removeFromFavorites, "Remove from Favorites"),
            (DisplayTexts.copy, "Copy"), (DisplayTexts.share, "Share"),
            (DisplayTexts.noFavorites, "No favorites yet. Tap the star on a card to add one."),
            (DisplayTexts.remove, "Remove"), (DisplayTexts.clearHistory, "Clear History"),
            (
                DisplayTexts.clearHistoryQuestion,
                "Clear your recent searches and saved answers? Favorites are kept."
            ),
            (DisplayTexts.sources, "Sources"), (DisplayTexts.done, "Done"),
            (DisplayTexts.alsoSaid, "Also said"),
            (DisplayTexts.cancel, "Cancel"), (DisplayTexts.dataSources, "Data Sources"),
            (DisplayTexts.licenses, "Licenses"), (DisplayTexts.about, "About"),
            (
                DisplayTexts.dictionaryLicense,
                "The dictionary is published under the Creative Commons Attribution-ShareAlike "
                    + "4.0 license (CC BY-SA 4.0), and anyone may download it."
            ),
            (
                DisplayTexts.categoriesByAI,
                "AI sorted part of the entries into their categories, told which sounds of some "
                    + "words go with which part of speech, and chose what comes first where a "
                    + "spelling has several meanings. A description it wrote is marked \"(AI)\" "
                    + "unless a source confirmed it. AI also wrote how most names from around the "
                    + "world are said, as near as American English comes, and how their own "
                    + "languages write and say them."
            ),
            (DisplayTexts.downloadDictionary, "Download the dictionary"),
            (DisplayTexts.appCode, "This app's code"), (DisplayTexts.sourceCode, "Source code"),
            (DisplayTexts.privacyPolicy, "Privacy policy"),
        ]
        for (resource, text) in texts {
            #expect(try DisplayTextsTests.shown(resource) == text)
        }
        #expect(DisplayTexts.appVersionLine(version: "1.0", build: "1") == "App version 1.0 (1)")
        #expect(
            try DisplayTextsTests.filled("App version %@ (%@)", "1.0", "1") == "App version 1.0 (1)"
        )
        #expect(
            DisplayTexts.dictionaryVersionLine("2026-12-16.2") == "Dictionary version 2026-12-16.2")
        #expect(
            try DisplayTextsTests.filled("Dictionary version %@", "x") == "Dictionary version x")
    }

    @Test
    internal func `D-250 the app's links`() {
        #expect(
            DisplayTexts.repositoryURL?.absoluteString
                == "https://github.com/advskel/pronunciationdict")
        #expect(
            DisplayTexts.privacyPolicyURL?.absoluteString
                == "https://github.com/advskel/pronunciationdict/blob/main/PRIVACY.md")
        #expect(
            DisplayTexts.dictionaryDownloadURL?.absoluteString
                == "https://github.com/advskel/pronunciationdict/releases/latest")
    }

    @Test
    internal func `REQ-UI-20 Licenses lists the app's code, the packages, then the sources`() {
        // D-259: swift-bart-g2p, the small model, is a package in the app.
        #expect(
            LicenseItem.all.map(\.fileName) == [
                "LICENSE", "GRDB.txt", "swift-bart-g2p.txt", "Wikipedia.txt", "Misaki.txt",
                "Wiktionary.txt",
                "AmEPD.txt", "CMUdict.txt", "wordfreq.txt",
            ])
        #expect(LicenseItem.all.first?.title == "This app's code")
        #expect(LicenseItem.all.last?.title == "wordfreq")
    }
}
