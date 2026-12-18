import PronounceFlow
import SwiftUI

/// One entry card: the spelling, the kind and context, the detail, and each pronunciation
/// (REQ-UI-10).
internal struct EntryCardView: View {
    /// The card.
    internal let card: EntryCard

    /// "from *base*" or "from *part* + *part*", the spellings in italics (REQ-UI-15).
    private var builtFromLine: Text {
        card.builtFrom.enumerated().reduce(Text(DisplayTexts.builtFrom)) { line, part in
            line + Text(verbatim: part.offset == 0 ? " " : DisplayTexts.partJoin)
                + Text(verbatim: part.element).italic()
        }
    }

    /// The card's lines.
    internal var body: some View {
        VStack(alignment: .leading) {
            // REQ-SEC-4: dictionary text is shown as plain text only.
            Text(verbatim: card.spelling)
                .font(.title2.bold())
            Text(verbatim: DisplayTexts.kindLine(of: card))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !card.builtFrom.isEmpty {
                // REQ-UI-15: a built card names what it was built from, in italics (D-248).
                builtFromLine
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if let detail = card.detail {
                Text(verbatim: detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(card.pronunciations.enumerated()), id: \.offset) { _, pronunciation in
                PronunciationRow(pronunciation: pronunciation)
                    .padding(.top)
            }
        }
    }
}
