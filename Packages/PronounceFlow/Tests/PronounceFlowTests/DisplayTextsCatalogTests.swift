import Foundation
import PronounceFallback
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests that every text with a value in it has, as the code makes it, its entry in the app's
/// String Catalog (REQ-UI-4, D-130, D-257, R3-8).
///
/// The tests read the key from the text the code makes, never from a key typed here, so a
/// changed wording or a value that is no text (which changes the key) fails them.
internal struct DisplayTextsCatalogTests {
    /// The package's source files, found from this file's place in the repository.
    private static let sourcesURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Sources/PronounceFlow")

    /// The file that makes every text with a value in it.
    private static let patternsFile = "DisplayTexts+Patterns.swift"

    /// How a text is made from a key of the catalog.
    private static let resourceCall = "LocalizedStringResource("

    /// A text made from a literal where it is shown, which no test could read the key of.
    private static let literalCall = "String(localized: \""

    /// The placeholder of a text value in a key.
    private static let textMark = "%@"

    /// The start of any placeholder in a key.
    private static let anyMark: Character = "%"

    /// Every text of the patterns file, made by the code with stand-in values, with the English
    /// text it then reads as.
    private static var patterns: [(LocalizedStringResource, String)] {
        let codes = [SmallModelEngine.code, AppleModelEngine.code]
        let licenses = ["CC-BY-SA-4.0", "Apache-2.0", "BSD-2-Clause", "CC0-1.0"]
        let fixed: [(LocalizedStringResource, String)] = [
            (DisplayTexts.originalLabel("Italian"), "Italian (original)"),
            (DisplayTexts.languageNameText("Slovak"), "Slovak name"),
            (DisplayTexts.nativeSoundText("高橋", "ta̠ka̠ha̠ɕi"), "高橋 ta̠ka̠ha̠ɕi"),
            (DisplayTexts.explainedUse("noun", "fish"), "noun (fish)"),
            (DisplayTexts.spelledTitle("Route", "surname"), "Route · surname"),
            (DisplayTexts.semicolonJoin("Lima, Ohio", "Lima"), "Lima, Ohio; Lima"),
            (DisplayTexts.moreText("16"), "16 more"),
            (DisplayTexts.allCommonText("3"), "All 3 are common in the US"),
            (DisplayTexts.alsoText("Lima, Ohio"), "also Lima, Ohio"),
            (DisplayTexts.localText("Worcester"), "Worcester (local)"),
            (DisplayTexts.ownPronunciationText("Ed Koch"), "Ed Koch (own pronunciation)"),
            (DisplayTexts.byAIText("Country in Europe"), "Country in Europe (AI)"),
            (DisplayTexts.spokenByAIText("Country in Europe"), "Country in Europe, written by AI"),
            (DisplayTexts.commaJoin("AmEPD", "CMUdict"), "AmEPD, CMUdict"),
            (DisplayTexts.slashedText("ɹoʊz"), "/ɹoʊz/"),
            (DisplayTexts.oneSourceText("Wikipedia"), "Source: Wikipedia"),
            (DisplayTexts.sourcesText("AmEPD, CMUdict"), "Sources: AmEPD, CMUdict"),
            (DisplayTexts.showingResultsText("Worcester"), "Showing results for Worcester."),
            (DisplayTexts.searchInsteadText("worcseter"), "Search instead for worcseter."),
            (DisplayTexts.builtFromText("walk"), "from walk"),
            (DisplayTexts.partsJoin("walk", "route"), "walk + route"),
            (DisplayTexts.spokenIPAText("ˈpibədi"), "IPA, ˈpibədi"),
            (DisplayTexts.searchLoadingText("1.2"), "Search 1.2 ms; key list loading"),
            (DisplayTexts.lookupLineText("12.3"), "Lookup 12.3 ms until the first card"),
            (DisplayTexts.evaluationProgressText("12", total: "361"), "Asked 12 of 361"),
            (
                DisplayTexts.searchLoadedText("1.2", load: "176.0", size: "11.3"),
                "Search 1.2 ms; key list 176.0 ms, 11.3 MB"
            ),
            (DisplayTexts.licenseText("CC BY-SA 4.0"), "License: CC BY-SA 4.0"),
            (DisplayTexts.appVersionText("1.0", build: "7"), "App version 1.0 (7)"),
            (DisplayTexts.dictionaryVersionText("2026-12-16.2"), "Dictionary version 2026-12-16.2"),
            (DisplayTexts.copiedText("live", said: "/laɪv/, LĪV"), "live: /laɪv/, LĪV"),
            (
                DisplayTexts.copiedText("Peabody", context: "a place", said: "/ˈpibədi/"),
                "Peabody (a place): /ˈpibədi/"
            ),
            (DisplayTexts.mayBeWrongEnding("blorf: /blɔɹf/"), "blorf: /blɔɹf/ (may be wrong)"),
        ]
        let engineNames = ["Small on-phone model", "Apple Intelligence"]
        let engines = zip(codes, engineNames).compactMap { code, name in
            DisplayTexts.engineNameText(of: code).map { ($0, name) }
        }
        let licenseNames = [
            "CC BY-SA 4.0", "Apache License 2.0", "BSD 2-Clause License", "CC0 1.0 (public domain)",
        ]
        let names = zip(licenses, licenseNames).compactMap { code, name in
            DisplayTexts.licenseNameText(of: code).map { ($0, name) }
        }
        return fixed + engines + names
    }

    /// The text of one of the package's source files.
    ///
    /// - Parameter name: The file's name.
    /// - Returns: Its text.
    /// - Throws: An error if the file cannot be read.
    private static func source(_ name: String) throws -> String {
        try String(contentsOf: sourcesURL.appendingPathComponent(name), encoding: .utf8)
    }

    @Test
    internal func `REQ-UI-4 every text with a value in it has its key in the String Catalog`()
        throws
    {
        for (resource, text) in Self.patterns {
            // The key the code made, looked up in the catalog; its English text is the key.
            #expect(
                try DisplayTextsTests.catalogText(resource.key) == resource.key,
                "not in the catalog: \(resource.key)")
            // Every value is text: a number would make another key, "%lld".
            let marks = resource.key.filter { $0 == Self.anyMark }.count
            #expect(marks == resource.key.components(separatedBy: Self.textMark).count - 1)
            #expect(String(localized: resource) == text)
        }
    }

    @Test
    internal func `REQ-UI-4 no text with a value in it is made outside the tested patterns`()
        throws
    {
        // Every text of the patterns file is in the list above.
        let made = try Self.source(Self.patternsFile).components(separatedBy: Self.resourceCall)
        #expect(made.count - 1 == Self.patterns.count)
        // And no file makes a text from a literal where it shows it, where an interpolated
        // value would give a key no test reads.
        let files = try FileManager.default.contentsOfDirectory(atPath: Self.sourcesURL.path)
            .filter { $0.hasSuffix(".swift") }
        #expect(files.contains(Self.patternsFile))
        for file in files {
            #expect(!(try Self.source(file).contains(Self.literalCall)), "in \(file)")
        }
        // A text with a value is made only in the patterns file: elsewhere no key holds an
        // interpolation.
        for file in files where file != Self.patternsFile {
            let texts = try Self.source(file).components(separatedBy: Self.resourceCall)
            for text in texts.dropFirst() {
                let literal = text.prefix { $0 != "," && $0 != ")" }
                #expect(!literal.contains("\\("), "in \(file): \(literal)")
            }
        }
    }

    @Test
    internal func `REQ-UI-17 a favorite whose copy cannot be read shows its kind and context`()
        throws
    {
        // R3-7: the row's second line, from the favorite's key alone.
        let place = FavoriteKey(
            spelling: "Peabody", kind: .place, context: "Peabody, Massachusetts", sound: "")
        let unread = FavoriteItem(key: place, card: nil)
        #expect(DisplayTexts.names(of: unread)?.text == "Place · Peabody, Massachusetts")
        let word = FavoriteKey(spelling: "lead", kind: .word, context: "", sound: "")
        #expect(DisplayTexts.names(of: FavoriteItem(key: word, card: nil))?.text == "Word")
        // With a copy that can be read, the line is the first of its card's.
        let shared = [
            try TestEntries.entry(
                "Rose",
                .place,
                [TestEntries.american("ɹoʊz", ["cmudict"])],
                context: "Rose Hill",
                detail: nil
            ),
            try TestEntries.entry("Rose", .name, [TestEntries.american("ɹoʊz", ["cmudict"])]),
        ]
        let card = try #require(CardBuilder(sources: []).card(ofCopy: shared))
        let name = FavoriteKey(spelling: "Rose", kind: .name, context: "", sound: "")
        #expect(
            DisplayTexts.names(of: FavoriteItem(key: name, card: card))?.text == "Place · Rose Hill"
        )
        #expect(DisplayTexts.names(of: FavoriteItem(key: name, card: nil))?.text == "Name")
    }

    @Test
    internal func `D-281 the weights are credited on Licenses, and CC BY-SA 4.0 is linked`()
        throws
    {
        let weights =
            "With the model's weights, bart_g2p.safetensors, from "
            + "PeterReid/graphemes_to_phonemes_en_us on Hugging Face, also under the Apache "
            + "License 2.0."
        #expect(try DisplayTextsTests.shown(DisplayTexts.bundledWeights) == weights)
        let details = LicenseItem.all.filter { $0.detail != nil }
        #expect(details.map(\.name) == ["swift-bart-g2p"])
        #expect(details.first?.detail == weights)
        #expect(
            DisplayTexts.dictionaryLicenseURL?.absoluteString
                == "https://creativecommons.org/licenses/by-sa/4.0/")
    }
}
