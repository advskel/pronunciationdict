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

    /// Whether the warm-up card has been drawn (P-DEV-4, O-252).
    @State private var warmedUp = false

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
                .background { warmUp }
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
    }

    /// The warm-up card, drawn once, hidden and out of VoiceOver's reach, in the lazy stack the
    /// cards use, then removed (P-DEV-4, O-252).
    @ViewBuilder private var warmUp: some View {
        if !warmedUp, let card = model.warmUpCard {
            ScrollView {
                LazyVStack {
                    EntryCardView(card: card, isFavorite: false) {
                        // The hidden card takes no taps (`allowsHitTesting` below).
                    }
                    .onAppear { warmedUp = true }
                }
            }
            .hidden()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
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
    ///
    /// The cards stand in a lazy stack, which lays out only what is on screen (P-DEV-4, O-252).
    @ViewBuilder private var content: some View {
        switch model.content {
        case .opening:
            ProgressView()
                .padding()

        case .problem(let problem):
            message(DisplayTexts.message(for: problem))

        case .hint where !model.showsRecentSearches:
            message(DisplayTexts.hint)

        case .nothingFound(let words):
            VStack {
                message(DisplayTexts.nothingFound)
                    .accessibilityFocused($answerFocused)
                if !words.isEmpty {
                    List { didYouMean(words) }
                }
            }

        case .cards(let cards, let words):
            CardStack(
                model: model,
                cards: cards,
                didYouMean: words,
                correction: nil,
                focus: $answerFocused
            )

        case .corrected(let correction, let cards):
            CardStack(
                model: model,
                cards: cards,
                didYouMean: [],
                correction: correction,
                focus: $answerFocused
            )

        default:
            List { rows }
        }
    }

    /// The rows of the one list: the recent searches, the suggestions, or the progress mark of a
    /// guess (REQ-UI-6, REQ-UI-7, D-269).
    @ViewBuilder private var rows: some View {
        switch model.content {
        case .hint:
            recentSearches

        case .suggestions(let texts):
            suggestions(texts)

        case .guessing(let words):
            // D-269: the quiet progress mark alone, below any "Did you mean" words.
            if !words.isEmpty {
                didYouMean(words)
            }
            guessingMark

        case .opening, .problem, .nothingFound, .cards, .corrected:
            // Shown without the list, in `content`.
            EmptyView()
        }
    }

    /// The quiet progress mark while the small on-phone model answers (`06` §4, REQ-FB-6, D-269).
    private var guessingMark: some View {
        ProgressView()
            .frame(maxWidth: .infinity)
            .listRowSeparator(.hidden)
    }

    /// The recent searches, newest first, each a button that looks it up, with a swipe to
    /// delete one and a button that deletes them all without asking (REQ-UI-7, D-253); a section
    /// of the one list.
    private var recentSearches: some View {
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
    /// - Returns: The rows.
    @ViewBuilder
    private func suggestions(_ texts: [String]) -> some View {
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
