import PronounceFlow
import SwiftUI

/// One line of what a card names: its tag, what names its first meaning beside it, and that one's
/// description and the next names under it, all small (REQ-UI-10, REQ-UI-27, D-430, D-441).
internal struct NamesLineView: View {
    /// The space between the lines.
    private static let lineSpace: CGFloat = 3

    /// The line.
    internal let line: KindMeanings

    /// The line.
    internal var body: some View {
        VStack(alignment: .leading, spacing: Self.lineSpace) {
            TagLineView(tag: DisplayTexts.tag(of: line), title: DisplayTexts.mainTitle(of: line))
            if let detail = DisplayTexts.underTitle(of: line) {
                Text(verbatim: detail)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.cardContext)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: DisplayTexts.spokenLine(of: line)))
    }
}
