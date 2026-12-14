import Foundation
import Observation
import PronounceKit

/// The state behind the search screen, and the lookup it runs on a submit (`06` §2 to §4,
/// `07` §1, D-124).
@preconcurrency
@MainActor
@Observable
public final class SearchModel {
    /// What the content area shows.
    public private(set) var content: SearchContent = .opening

    /// What the field holds, kept as typed.
    private var typed = ""

    /// The dictionary, once opened.
    private var dictionary: OpenedDictionary?

    /// The number of the latest lookup, so that an earlier one that ends later is ignored.
    private var latest = 0

    /// Opens the dictionary.
    @ObservationIgnored private let opener:
        @Sendable () async -> Result<
            OpenedDictionary, DictionaryProblem
        >

    /// What the field holds: at most P-FB-1 characters (REQ-FLOW-2).
    ///
    /// Editing keeps the last result, and an empty field shows the hint (D-128). Typing never
    /// starts a lookup (REQ-FLOW-1).
    public var query: String {
        get { typed }
        set {
            typed = String(newValue.prefix(FlowConstants.longestQuery))
            guard typed.isEmpty, isSearchEnabled else {
                return
            }
            latest += 1
            content = .hint
        }
    }

    /// Whether the field takes input: not while the dictionary opens, nor when it cannot be used
    /// (`06` §4).
    public var isSearchEnabled: Bool {
        switch content {
        case .opening, .problem:
            false

        case .hint, .cards, .nothingFound:
            true
        }
    }

    /// Makes the model with a way to open the dictionary.
    ///
    /// - Parameter opener: Opens the dictionary, or gives the problem that stops its use.
    @preconcurrency
    public init(
        opener: @escaping @Sendable () async -> Result<OpenedDictionary, DictionaryProblem>
    ) {
        self.opener = opener
    }

    /// Makes the model for a dictionary file.
    ///
    /// - Parameter dictionaryURL: The file, or nil when the app bundle has none.
    public convenience init(dictionaryURL: URL?) {
        self.init { await OpenedDictionary.open(url: dictionaryURL) }
    }

    /// Runs step 1 of the lookup and builds the cards, off the main actor (REQ-ARCH-5).
    ///
    /// - Parameters:
    ///   - text: What the user typed.
    ///   - opened: The dictionary.
    /// - Returns: The cards, or the problem a failed read stands for.
    @concurrent
    nonisolated private static func look(up text: String, in opened: OpenedDictionary)
        async -> Result<[EntryCard], DictionaryProblem>
    {
        do {
            let entries = try await ExactLookup(reader: opened.reader).entries(for: text)
            return .success(CardBuilder(sources: opened.sources).cards(for: entries))
        } catch {
            return .failure(DictionaryProblem(error))
        }
    }

    /// Opens the dictionary, once, and shows the hint or the dictionary problem (REQ-DB-3).
    public func start() async {
        guard case .opening = content, dictionary == nil else {
            return
        }
        switch await opener() {
        case .success(let opened):
            dictionary = opened
            content = .hint

        case .failure(let problem):
            content = .problem(problem)
        }
    }

    /// Runs the lookup for what the field holds (REQ-FLOW-1, REQ-UI-8).
    ///
    /// A query whose search key is empty does nothing (REQ-FLOW-2). A read that fails shows the
    /// dictionary problem, the only error a user sees (REQ-UI-16).
    public func submit() async {
        let text = typed
        guard isSearchEnabled, let opened = dictionary, !SpellingKeys.searchKey(text).isEmpty
        else {
            return
        }
        latest += 1
        let lookup = latest
        let outcome = await Self.look(up: text, in: opened)
        guard lookup == latest else {
            return
        }
        switch outcome {
        case .success(let cards):
            content = cards.isEmpty ? .nothingFound : .cards(cards)

        case .failure(let problem):
            content = .problem(problem)
        }
    }

    /// Lets the model go when the screen does.
    deinit {
        // Nothing to release: the dictionary closes itself.
    }
}
