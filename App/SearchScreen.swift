import PronounceFallback
import PronounceFlow
import PronounceStore
import SwiftUI

/// The search screen: the field, and one content area below it (REQ-UI-1, REQ-UI-2).
internal struct SearchScreen: View {
    /// The state behind the screen, on the dictionary in the app bundle (REQ-DB-1, D-124).
    ///
    /// Each window has a screen of its own, so each has its own state: on iPad, typing in one
    /// window changes nothing in another (R1-24, REQ-UI-3).
    @State private var model: SearchModel

    /// Whether Favorites is open (REQ-UI-17).
    @State private var showsFavorites = false

    /// Whether Settings is open (REQ-UI-18).
    @State private var showsSettings = false

    /// Whether Data Sources is open from a tapped source name (REQ-UI-13).
    @State private var showsDataSources = false

    /// Whether VoiceOver is on the answer of the last search (REQ-A11Y-1, D-331).
    @AccessibilityFocusState private var answerFocused: Bool

    /// The text size, which at accessibility sizes stacks the recent searches' header
    /// (REQ-A11Y-2).
    @Environment(\.dynamicTypeSize)
    private var typeSize

    /// The field and the content area.
    internal var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                // REQ-UI-5: the system's search field has a clear button and a Search key.
                .searchable(
                    text: $model.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text(DisplayTexts.placeholder)
                )
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                // REQ-FLOW-1: a lookup starts only on a submit.
                .onSubmit(of: .search) {
                    Task { await model.submit() }
                }
                // `06` §4: search is disabled while the dictionary cannot be used.
                .disabled(!model.isSearchEnabled)
                .toolbar { toolbar }
                // D-331: after each search VoiceOver moves to its answer, once; a guess that
                // changes the card in place does not move it again.
                .onChange(of: model.answersShown) {
                    answerFocused = true
                }
                .readableContentWidth()
        }
        .task { await model.start() }
        .sheet(isPresented: $showsFavorites) {
            FavoritesScreen(userData: model.userData) { favorite in
                // REQ-UI-17: a tapped favorite is looked up afresh, as a recent search is.
                showsFavorites = false
                Task { await model.submit(favorite: favorite) }
            }
        }
        .sheet(isPresented: $showsSettings) {
            SettingsScreen(model: model)
        }
        .sheet(isPresented: $showsDataSources) {
            NavigationStack {
                DataSourcesScreen(sources: model.sources)
            }
        }
    }

    /// The Favorites and Settings buttons (D-257).
    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                showsSettings = true
            } label: {
                Label {
                    Text(DisplayTexts.settings)
                } icon: {
                    Image(systemName: "gearshape")
                }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showsFavorites = true
            } label: {
                Label {
                    Text(DisplayTexts.favorites)
                } icon: {
                    Image(systemName: "star")
                }
            }
        }
    }

    /// What the content area shows (REQ-UI-2, `06` §4).
    @ViewBuilder private var content: some View {
        switch model.content {
        case .opening:
            ProgressView()
                .padding()

        case .problem(let problem):
            message(DisplayTexts.message(for: problem))

        case .hint:
            if model.showsRecentSearches {
                recentSearches
            } else {
                message(DisplayTexts.hint)
            }

        case .nothingFound(let words):
            VStack {
                message(DisplayTexts.nothingFound)
                    .accessibilityFocused($answerFocused)
                if !words.isEmpty {
                    List { didYouMean(words) }
                }
            }

        case .suggestions(let texts):
            suggestions(texts)

        case .guessing(let words):
            // D-269: the quiet progress mark alone, below any "Did you mean" words.
            List {
                if !words.isEmpty {
                    didYouMean(words)
                }
                guessingMark
            }

        case .cards(let cards, let words):
            List {
                if !words.isEmpty {
                    didYouMean(words)
                }
                ForEach(cards, id: \.position) { card in
                    cardView(card, isFirst: card.position == cards.first?.position)
                }
                if model.isGuessing {
                    guessingMark
                }
            }

        case .corrected(let correction, let cards):
            List {
                correctionLine(correction)
                ForEach(cards, id: \.position) { card in
                    cardView(card, isFirst: false)
                }
            }
        }
    }

    /// The quiet progress mark while the small on-phone model answers (`06` §4, REQ-FB-6, D-269).
    private var guessingMark: some View {
        ProgressView()
            .frame(maxWidth: .infinity)
            .listRowSeparator(.hidden)
    }

    /// The recent searches, newest first, each a button that looks it up, with a swipe to
    /// delete one and a button that deletes them all without asking (REQ-UI-7, D-253).
    private var recentSearches: some View {
        List {
            Section {
                ForEach(model.userData.recentSearches, id: \.key) { search in
                    Button {
                        Task { await model.submit(recent: search) }
                    } label: {
                        // REQ-SEC-4: the query is shown as typed, never read as Markdown.
                        Text(verbatim: search.query)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            Task { await model.userData.delete(search) }
                        } label: {
                            Text(DisplayTexts.delete)
                        }
                    }
                }
            } header: {
                // REQ-A11Y-2: at accessibility sizes the button goes under the heading.
                let layout =
                    typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading))
                    : AnyLayout(HStackLayout())
                layout {
                    Text(DisplayTexts.recentSearches)
                    Spacer()
                    Button {
                        Task { await model.userData.clearRecentSearches() }
                    } label: {
                        Text(DisplayTexts.clear)
                    }
                }
            }
        }
    }

    /// Makes the screen.
    ///
    /// - Parameters:
    ///   - keyList: The key list, loaded once and shared by every window (REQ-SRCH-1,
    ///     REQ-UI-3).
    ///   - userData: The phone's own data, shared by every window (REQ-UI-3).
    ///   - fallback: The engines of step 7, shared by every window (REQ-FB-2).
    internal init(keyList: KeyListLoader, userData: UserData, fallback: Fallback) {
        _model = State(
            initialValue: SearchModel(
                dictionaryURL: Bundle.main.url(forResource: "dictionary", withExtension: "sqlite"),
                keyList: keyList,
                userData: userData,
                fallback: fallback
            ))
    }

    /// A card with its star, its menu, and its source names that open Data Sources
    /// (REQ-UI-13, REQ-UI-14).
    ///
    /// - Parameters:
    ///   - card: The card.
    ///   - isFirst: Whether it is the first card, where VoiceOver goes after a search (D-331).
    /// - Returns: The card's view.
    private func cardView(_ card: EntryCard, isFirst: Bool) -> some View {
        EntryCardView(
            card: card,
            isFavorite: model.userData.isFavorite(card),
            toggleFavorite: { Task { await model.userData.toggleFavorite(card) } },
            showSources: { showsDataSources = true },
            focus: isFirst ? $answerFocused : nil
        )
    }

    /// The correction line: "Showing results for *Worcester*. Search instead for *worcseter*.",
    /// whose second sentence is a button that looks up the query as typed (REQ-UI-15,
    /// REQ-FLOW-6).
    ///
    /// - Parameter correction: The correction.
    /// - Returns: The line.
    private func correctionLine(_ correction: SearchCorrection) -> some View {
        VStack(alignment: .leading) {
            // REQ-SEC-4: dictionary text and the typed query are shown as they are.
            Text(DisplayTexts.showingResults(for: correction.shown))
                .accessibilityFocused($answerFocused)
            Button {
                Task { await model.searchInstead() }
            } label: {
                Text(DisplayTexts.searchInstead(for: correction.typed))
            }
            // R4-37: only the button runs "Search instead"; a tap on the sentence does nothing.
            .buttonStyle(.borderless)
        }
    }

    /// The "Did you mean" words, each a button that looks it up (REQ-UI-15, D-249).
    ///
    /// - Parameter words: The words, from the dictionary.
    /// - Returns: The section.
    private func didYouMean(_ words: [String]) -> some View {
        Section {
            ForEach(words, id: \.self) { word in
                Button {
                    Task { await model.submit(didYouMean: word) }
                } label: {
                    Text(verbatim: word)
                }
            }
        } header: {
            Text(DisplayTexts.didYouMean)
        }
    }

    /// The suggestions, each a button that looks its text up, and in a Debug build the line of
    /// their times (REQ-UI-6, REQ-UI-24).
    ///
    /// - Parameter texts: The suggestions' texts, which come from the dictionary.
    /// - Returns: The list.
    private func suggestions(_ texts: [String]) -> some View {
        List {
            ForEach(texts, id: \.self) { text in
                Button {
                    Task { await model.submit(suggestion: text) }
                } label: {
                    // REQ-SEC-4: dictionary text is shown as it is, never read as Markdown.
                    Text(verbatim: text)
                }
            }
            #if DEBUG
                // REQ-UI-24, D-240: the times, in Debug builds only; nothing is logged.
                if let times = model.suggestionTimes {
                    Text(verbatim: DisplayTexts.suggestionLine(of: times))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            #endif
        }
    }

    /// A one-line message in the content area.
    ///
    /// - Parameter text: The message.
    /// - Returns: The message's view.
    private func message(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding()
    }
}
