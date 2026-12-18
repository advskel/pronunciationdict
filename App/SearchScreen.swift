import PronounceFlow
import SwiftUI

/// The search screen: the field, and one content area below it (REQ-UI-1, REQ-UI-2).
internal struct SearchScreen: View {
    /// The state behind the screen, on the dictionary in the app bundle (REQ-DB-1, D-124).
    ///
    /// Each window has a screen of its own, so each has its own state: on iPad, typing in one
    /// window changes nothing in another (R1-24, REQ-UI-3).
    @State private var model: SearchModel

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
        }
        .task { await model.start() }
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
            message(DisplayTexts.hint)

        case .nothingFound:
            message(DisplayTexts.nothingFound)

        case .suggestions(let texts):
            suggestions(texts)

        case .cards(let cards):
            List(cards, id: \.position) { card in
                EntryCardView(card: card)
            }
        }
    }

    /// Makes the screen.
    ///
    /// - Parameter keyList: The key list, loaded once and shared by every window (REQ-SRCH-1,
    ///   REQ-UI-3).
    internal init(keyList: KeyListLoader) {
        _model = State(
            initialValue: SearchModel(
                dictionaryURL: Bundle.main.url(forResource: "dictionary", withExtension: "sqlite"),
                keyList: keyList))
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
