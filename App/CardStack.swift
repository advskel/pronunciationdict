import PronounceFlow
import SwiftUI

/// The cards of a search, in a lazy stack that lays out only the cards on screen, below the
/// correction line or the "Did you mean" words (REQ-UI-8, REQ-UI-15, P-DEV-4, D-380).
internal struct CardStack: View {
    /// The state behind the search screen.
    internal let model: SearchModel

    /// The cards.
    internal let cards: [EntryCard]

    /// The "Did you mean" words, from the dictionary.
    internal let words: [String]

    /// The correction, when the cards are a corrected query's.
    internal let correction: SearchCorrection?

    /// Where VoiceOver goes after a search: the first card's spelling or the correction line
    /// (D-331).
    internal let focus: AccessibilityFocusState<Bool>.Binding

    /// The stack.
    internal var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let correction {
                    correctionLine(correction)
                        .padding()
                    Divider()
                }
                if !words.isEmpty {
                    didYouMeanStack(words)
                    Divider()
                }
                ForEach(cards, id: \.position) { card in
                    if card.position != cards.first?.position {
                        // D-384: a gray band, not a hairline, between two results.
                        CardGap()
                    }
                    cardView(
                        card,
                        isFirst: correction == nil && card.position == cards.first?.position
                    )
                    .padding()
                    .onAppear { cardShown(card, of: cards) }
                }
                if correction == nil, model.isGuessing {
                    guessingMark
                        .padding()
                }
                lookupLine
                    .padding()
            }
            // Wrapped lines inside buttons start at the left, as they did in a list.
            .multilineTextAlignment(.leading)
        }
    }

    /// The quiet progress mark while the small on-phone model answers (`06` §4, REQ-FB-6, D-269).
    private var guessingMark: some View {
        ProgressView()
            .frame(maxWidth: .infinity)
    }

    /// The Debug line under the cards: the last lookup's time until its first card showed, in a
    /// Debug build only (REQ-UI-24, P-DEV-4, D-369); nothing is logged.
    @ViewBuilder private var lookupLine: some View {
        #if DEBUG
            if let time = model.lookupTime {
                Text(verbatim: DisplayTexts.lookupLine(of: time))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        #endif
    }

    /// Makes the stack.
    ///
    /// - Parameters:
    ///   - model: The state behind the search screen.
    ///   - cards: The cards.
    ///   - words: The "Did you mean" words, from the dictionary.
    ///   - correction: The correction, when the cards are a corrected query's.
    ///   - focus: Where VoiceOver goes after a search (D-331).
    internal init(
        model: SearchModel,
        cards: [EntryCard],
        didYouMean words: [String],
        correction: SearchCorrection?,
        focus: AccessibilityFocusState<Bool>.Binding
    ) {
        self.model = model
        self.cards = cards
        self.words = words
        self.correction = correction
        self.focus = focus
    }

    /// Ends the lookup's time when its first card comes on screen, in a Debug build only
    /// (REQ-UI-24, D-369).
    ///
    /// - Parameters:
    ///   - card: The card that came on screen.
    ///   - cards: The cards shown.
    private func cardShown(_ card: EntryCard, of cards: [EntryCard]) {
        #if DEBUG
            if card.position == cards.first?.position {
                model.firstCardAppeared()
            }
        #endif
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
            focus: isFirst ? focus : nil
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
                .accessibilityFocused(focus)
            Button {
                Task { await model.searchInstead() }
            } label: {
                Text(DisplayTexts.searchInstead(for: correction.typed))
            }
            // R4-37: only the button runs "Search instead"; a tap on the sentence does nothing.
            .buttonStyle(.borderless)
        }
    }

    /// The "Did you mean" words above the cards, each a button that looks it up (REQ-UI-15,
    /// D-249).
    ///
    /// - Parameter words: The words, from the dictionary.
    /// - Returns: The words under their heading.
    private func didYouMeanStack(_ words: [String]) -> some View {
        VStack(alignment: .leading) {
            Text(DisplayTexts.didYouMean)
                .font(.footnote)
                .foregroundStyle(.secondary)
            ForEach(words, id: \.self) { word in
                Button {
                    Task { await model.submit(didYouMean: word) }
                } label: {
                    Text(verbatim: word)
                }
            }
        }
        .padding()
    }
}
