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

    /// D-254: the name VoiceOver reads for a card's menu of Copy and Share.
    public static var moreActions: LocalizedStringResource {
        LocalizedStringResource("More", comment: "D-254: the menu of Copy and Share on a card")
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

    /// A source's license line on Data Sources, its license named in words (REQ-UI-19, D-257).
    ///
    /// - Parameter code: The license as the dictionary's `source` table stores it.
    /// - Returns: The line, such as "License: CC BY-SA 4.0".
    public static func licenseLine(of code: String) -> String {
        let name = licenseName(of: code)
        return String(localized: "License: \(name)", comment: "D-257: a source's license")
    }

    /// A license named in words: the three codes the manifest uses, and any other as stored
    /// (D-257).
    ///
    /// - Parameter code: The license as stored.
    /// - Returns: Its name.
    public static func licenseName(of code: String) -> String {
        switch code {
        case FlowConstants.ccBySALicense:
            String(localized: "CC BY-SA 4.0", comment: "D-257: the license CC-BY-SA-4.0")

        case FlowConstants.apacheLicense:
            String(localized: "Apache License 2.0", comment: "D-257: the license Apache-2.0")

        case FlowConstants.bsdLicense:
            String(localized: "BSD 2-Clause License", comment: "D-257: the license BSD-2-Clause")

        default:
            code
        }
    }

    /// About's line of the app's version (REQ-UI-20, D-257).
    ///
    /// - Parameters:
    ///   - version: The version, such as "1.0".
    ///   - build: The build, such as "1".
    /// - Returns: The line, such as "App version 1.0 (1)".
    public static func appVersionLine(version: String, build: String) -> String {
        String(localized: "App version \(version) (\(build))", comment: "D-257: About")
    }

    /// About's line of the dictionary's data version (REQ-UI-20, D-257).
    ///
    /// - Parameter version: The data version, such as "2026-12-16.2".
    /// - Returns: The line, such as "Dictionary version 2026-12-16.2".
    public static func dictionaryVersionLine(_ version: String) -> String {
        String(localized: "Dictionary version \(version)", comment: "D-257: About")
    }

    /// The line Copy puts on the pasteboard and Share sends: the card's first pronunciation only,
    /// after its spelling and any context (REQ-UI-14, D-252).
    ///
    /// - Parameter card: The card.
    /// - Returns: The line, such as `Peabody (Peabody, Massachusetts): /ˈpibədi/, PEE-buh-dee`;
    ///   a guess or an AI answer ends with " (may be wrong)".
    public static func copiedLine(of card: EntryCard) -> String {
        guard let first = card.pronunciations.first else {
            return card.spelling
        }
        let said = saidPart(of: first)
        let line =
            card.context.isEmpty
            ? String(
                localized: "\(card.spelling): \(said)",
                comment: "D-252: the copied line of a card without a context")
            : String(
                localized: "\(card.spelling) (\(card.context)): \(said)",
                comment: "D-252: the copied line of a card with a context")
        guard first.flags.contains(.mayBeWrong) else {
            return line
        }
        return String(
            localized: "\(line) (may be wrong)",
            comment: "D-252: the end of the copied line of a guess or an AI answer")
    }

    /// The part of the copied line that says the pronunciation: its IPA between slashes, then
    /// its respelling when it has one (D-252).
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The part, such as `/ˈpibədi/, PEE-buh-dee`.
    private static func saidPart(of pronunciation: CardPronunciation) -> String {
        guard let respelling = pronunciation.respelling else {
            return ipa(of: pronunciation)
        }
        return String(
            localized: "\(ipa(of: pronunciation)), \(respelling)",
            comment: "D-130, D-252: a comma between two parts")
    }
}
