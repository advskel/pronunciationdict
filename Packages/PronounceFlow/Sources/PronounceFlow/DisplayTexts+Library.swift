import Foundation

/// The texts of recent searches, favorites, Copy and Share, Settings, and the credits (`06` §2,
/// §3, §5, D-252, D-257), each a key of the app's String Catalog (REQ-UI-4).
extension DisplayTexts {
    /// D-257: the Favorites button and screen.
    public static var favorites: LocalizedStringResource {
        LocalizedStringResource("Favorites", comment: "D-257: the Favorites button and title")
    }

    /// D-257: the Settings button and screen.
    public static var settings: LocalizedStringResource {
        LocalizedStringResource("Settings", comment: "D-257: the Settings button and title")
    }

    /// D-257: the heading of the recent searches.
    public static var recentSearches: LocalizedStringResource {
        LocalizedStringResource("Recent searches", comment: "D-257: above the recent searches")
    }

    /// D-257: the button that deletes every recent search.
    public static var clear: LocalizedStringResource {
        LocalizedStringResource("Clear", comment: "D-257: deletes every recent search")
    }

    /// D-257: the swipe action that deletes one recent search.
    public static var delete: LocalizedStringResource {
        LocalizedStringResource("Delete", comment: "D-257: deletes one recent search")
    }

    /// D-257: the star of a card that is not a favorite.
    public static var addToFavorites: LocalizedStringResource {
        LocalizedStringResource("Add to Favorites", comment: "D-257: the star, off")
    }

    /// D-257: the star of a card that is a favorite.
    public static var removeFromFavorites: LocalizedStringResource {
        LocalizedStringResource("Remove from Favorites", comment: "D-257: the star, on")
    }

    /// D-257: the action that copies a card's line.
    public static var copy: LocalizedStringResource {
        LocalizedStringResource("Copy", comment: "D-257: copies a card's line")
    }

    /// D-257: the action that shares a card's line.
    public static var share: LocalizedStringResource {
        LocalizedStringResource("Share", comment: "D-257: shares a card's line")
    }

    /// D-439: the name of a card's Sources button and of its action in the long press, and the
    /// title of the sheet they open.
    public static var sources: LocalizedStringResource {
        LocalizedStringResource("Sources", comment: "D-439: shows a card's sources")
    }

    /// D-439: the button that closes a card's sources.
    public static var done: LocalizedStringResource {
        LocalizedStringResource("Done", comment: "D-439: closes a card's sources")
    }

    /// REQ-UI-11: the heading of a card's other sounds.
    public static var alsoSaid: LocalizedStringResource {
        LocalizedStringResource("Also said", comment: "REQ-UI-11: above a card's other sounds")
    }

    /// REQ-UI-34: under the two main sounds of a card (D-541).
    public static var bothCommon: LocalizedStringResource {
        LocalizedStringResource(
            "Both are common in the US",
            comment: "REQ-UI-34: under two sounds that are about as common")
    }

    /// D-257: what an empty Favorites says.
    public static var noFavorites: LocalizedStringResource {
        LocalizedStringResource(
            "No favorites yet. Tap the star on a card to add one.",
            comment: "D-257: Favorites with none")
    }

    /// D-257: the swipe action that removes a favorite.
    public static var remove: LocalizedStringResource {
        LocalizedStringResource("Remove", comment: "D-257: removes a favorite")
    }

    /// D-528: Settings' row for how fast the Listen button speaks (REQ-UI-33).
    public static var speakingSpeed: LocalizedStringResource {
        LocalizedStringResource(
            "Speaking speed", comment: "D-528: how fast the Listen button speaks")
    }

    /// D-257: the button that clears the history, and its confirmation's button.
    public static var clearHistory: LocalizedStringResource {
        LocalizedStringResource("Clear History", comment: "D-257: Settings' Clear History")
    }

    /// D-257: the question Clear History asks first (REQ-UI-18).
    public static var clearHistoryQuestion: LocalizedStringResource {
        LocalizedStringResource(
            "Clear your recent searches and saved answers? Favorites are kept.",
            comment: "D-257: the confirmation of Clear History")
    }

    /// D-257: the button that keeps the history.
    public static var cancel: LocalizedStringResource {
        LocalizedStringResource("Cancel", comment: "D-257: keeps the history")
    }

    /// D-257: the Data Sources row and screen.
    public static var dataSources: LocalizedStringResource {
        LocalizedStringResource("Data Sources", comment: "D-257: the Data Sources row and title")
    }

    /// D-257: the Licenses row and screen.
    public static var licenses: LocalizedStringResource {
        LocalizedStringResource("Licenses", comment: "D-257: the Licenses row and title")
    }

    /// D-257: the About row and screen.
    public static var about: LocalizedStringResource {
        LocalizedStringResource("About", comment: "D-257: the About row and title")
    }

    /// D-257: what Data Sources says first, about the dictionary's license (REQ-UI-19).
    public static var dictionaryLicense: LocalizedStringResource {
        LocalizedStringResource(
            """
            The dictionary is published under the Creative Commons Attribution-ShareAlike 4.0 \
            license (CC BY-SA 4.0), and anyone may download it.
            """,
            comment: "D-257: the dictionary's license on Data Sources")
    }

    /// D-406: what Data Sources says of the AI's part in the entries (REQ-UI-19, D-444, D-447);
    /// it names no company and no model (D-312).
    public static var categoriesByAI: LocalizedStringResource {
        LocalizedStringResource(
            """
            AI sorted part of the entries into their categories, told which sounds of some words \
            go with which part of speech, and chose what comes first where a spelling has several \
            meanings. A description it wrote is marked "(AI)" unless a source confirmed it. AI \
            also wrote how most names from around the world are said, as near as American \
            English comes, and how their own languages write and say them.
            """,
            comment: "D-406: the AI's part in the entries, on Data Sources")
    }

    /// D-257: the link to the dictionary's download (D-250).
    public static var downloadDictionary: LocalizedStringResource {
        LocalizedStringResource(
            "Download the dictionary", comment: "D-257: the link to the latest release")
    }

    /// D-257: the row of Licenses for this app's own code.
    public static var appCode: LocalizedStringResource {
        LocalizedStringResource("This app's code", comment: "D-257: the app's own license")
    }

    /// D-257: the link to the repository in About.
    public static var sourceCode: LocalizedStringResource {
        LocalizedStringResource("Source code", comment: "D-257: About's link to the repository")
    }

    /// D-257: the link to the privacy policy in About.
    public static var privacyPolicy: LocalizedStringResource {
        LocalizedStringResource("Privacy policy", comment: "D-257: About's link to the policy")
    }

    /// The repository, which About links to (D-250).
    public static var repositoryURL: URL? { URL(string: FlowConstants.repository) }

    /// The privacy policy, which About links to (D-250).
    public static var privacyPolicyURL: URL? { URL(string: FlowConstants.privacyPolicy) }

    /// The latest release, where the dictionary is downloaded (D-250).
    public static var dictionaryDownloadURL: URL? { URL(string: FlowConstants.dictionaryDownload) }

    /// The text of CC BY-SA 4.0, which the sentence about the dictionary's license links to
    /// (REQ-UI-19, D-281).
    public static var dictionaryLicenseURL: URL? { URL(string: FlowConstants.ccBySADeed) }

    /// D-281: under swift-bart-g2p's name on Licenses, the weights bundled with it and where
    /// they come from (`09` §2).
    public static var bundledWeights: LocalizedStringResource {
        LocalizedStringResource(
            """
            With the model's weights, bart_g2p.safetensors, from \
            PeterReid/graphemes_to_phonemes_en_us on Hugging Face, also under the Apache \
            License 2.0.
            """,
            comment: "D-281: the weights bundled with swift-bart-g2p, on Licenses")
    }

    /// The name of a speaking speed (REQ-UI-33).
    ///
    /// - Parameter speed: The speed.
    /// - Returns: The name.
    public static func name(of speed: SpeechSpeed) -> LocalizedStringResource {
        switch speed {
        case .slowest:
            LocalizedStringResource("Very slow", comment: "D-528: a speaking speed")

        case .slow:
            LocalizedStringResource("Slow", comment: "D-528: a speaking speed")

        case .normal:
            LocalizedStringResource("Normal", comment: "D-528: a speaking speed")

        case .fast:
            LocalizedStringResource("Fast", comment: "D-528: a speaking speed")
        }
    }

    /// A source's license line on Data Sources, its license named in words (REQ-UI-19, D-257).
    ///
    /// - Parameter code: The license as the dictionary's `source` table stores it.
    /// - Returns: The line, such as "License: CC BY-SA 4.0".
    public static func licenseLine(of code: String) -> String {
        String(localized: licenseText(licenseName(of: code)))
    }

    /// A source's credit as plain text, in which a web address is a link (REQ-UI-19, REQ-SEC-4):
    /// JMnedict's license asks for one to its page (`09` §2).
    ///
    /// - Parameter credit: The credit as stored.
    /// - Returns: The text.
    public static func credit(_ credit: String) -> AttributedString {
        var text = AttributedString(credit)
        for address in credit.matches(of: /https:\/\/[^\s,;()]+/).map(\.output) {
            if let url = URL(string: String(address)), let range = text.range(of: address) {
                text[range].link = url
            }
        }
        return text
    }

    /// A license named in words: the four codes of the `source` table, and any other as stored
    /// (D-257).
    ///
    /// - Parameter code: The license as stored.
    /// - Returns: Its name.
    public static func licenseName(of code: String) -> String {
        licenseNameText(of: code).map { String(localized: $0) } ?? code
    }

    /// About's line of the app's version (REQ-UI-20, D-257).
    ///
    /// - Parameters:
    ///   - version: The version, such as "1.0".
    ///   - build: The build, such as "1".
    /// - Returns: The line, such as "App version 1.0 (1)".
    public static func appVersionLine(version: String, build: String) -> String {
        String(localized: appVersionText(version, build: build))
    }

    /// About's line of the dictionary's data version (REQ-UI-20, D-257).
    ///
    /// - Parameter version: The data version, such as "2026-12-16.2".
    /// - Returns: The line, such as "Dictionary version 2026-12-16.2".
    public static func dictionaryVersionLine(_ version: String) -> String {
        String(localized: dictionaryVersionText(version))
    }

    /// What stands under a card's main sounds when it has several (REQ-UI-34, D-541).
    ///
    /// - Parameter card: The card.
    /// - Returns: The line, which counts them, or nil for a card with one.
    public static func mainSoundsLine(of card: EntryCard) -> String? {
        let others = card.mainSounds.dropFirst()
        guard let second = others.first else {
            return nil
        }
        return second == others.last
            ? String(localized: bothCommon)
            : String(localized: allCommonText(card.mainSounds.count.formatted()))
    }

    /// The line Copy puts on the pasteboard and Share sends: the card's main pronunciations only,
    /// after its spelling, and the context of a card that names one thing, unless it is only the
    /// spelling, or a split word's part of speech (REQ-UI-14, D-252, D-396, D-430).
    ///
    /// - Parameter card: The card.
    /// - Returns: The line, such as `Peabody (Peabody, Massachusetts): /ˈpibədi/, PEE-buh-dee`;
    ///   a guess or an AI answer ends with " (may be wrong)".
    public static func copiedLine(of card: EntryCard) -> String {
        guard let first = card.pronunciations.first else {
            return card.spelling
        }
        let said = joinedBySemicolons(card.mainSounds.map(saidPart(of:)))
        let named = card.onlyMeaning.flatMap { $0.contextIsSpelling ? nil : $0.context } ?? ""
        // D-430: a word split by its parts of speech says which it is.
        let context =
            named.isEmpty ? senseText(of: card.names.first?.uses.map(\.sense) ?? []) : named
        let line =
            context.isEmpty
            ? String(localized: copiedText(card.spelling, said: said))
            : String(localized: copiedText(card.spelling, context: context, said: said))
        guard first.flags.contains(.mayBeWrong) else {
            return line
        }
        return String(localized: mayBeWrongEnding(line))
    }

    /// The part of the copied line that says the pronunciation: its IPA between slashes, then
    /// the letters of its respelling when it has one, with no line under any (D-252, D-443).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The part, such as `/ˈpibədi/, PEE-buh-dee`.
    private static func saidPart(of pronunciation: CardPronunciation) -> String {
        guard let respelling = pronunciation.respelling else {
            return ipa(of: pronunciation)
        }
        return String(localized: commaJoin(ipa(of: pronunciation), respelling.text))
    }
}
