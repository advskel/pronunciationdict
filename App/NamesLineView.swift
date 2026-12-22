import PronounceFlow
import SwiftUI

/// One line of what a card names: its tag, what names its first meaning beside it, and that one's
/// description and the next names under it (REQ-UI-10, D-430).
internal struct NamesLineView: View {
    /// The space between the lines.
    private static let lineSpace: CGFloat = 3

    /// The line.
    internal let line: KindMeanings

    /// Whether the line is the card's first, whose tag is filled.
    internal let isFirst: Bool

    /// The text size, which at accessibility sizes puts the name under the tag (REQ-A11Y-2).
    @Environment(\.dynamicTypeSize)
    private var typeSize

    /// The line.
    internal var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        VStack(alignment: .leading, spacing: Self.lineSpace) {
            layout {
                TagView(text: DisplayTexts.tag(of: line), isFilled: isFirst)
                if let title = DisplayTexts.mainTitle(of: line) {
                    // REQ-SEC-4: dictionary text is shown as plain text only.
                    Text(verbatim: title)
                        .font(isFirst ? .body.weight(.semibold) : .body)
                }
            }
            if let detail = DisplayTexts.underTitle(of: line) {
                Text(verbatim: detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: DisplayTexts.spokenLine(of: line)))
    }
}
