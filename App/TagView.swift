import SwiftUI

/// The tag of what a sound names, such as "Place" or "Language / People": its text and a thin
/// border in the accent color, with nothing behind them (REQ-UI-10, REQ-UI-27, D-440).
internal struct TagView: View {
    /// The corner's radius.
    private static let radius: CGFloat = 6

    /// The border's width.
    private static let border: CGFloat = 1

    /// The space at the text's sides.
    private static let sideSpace: CGFloat = 7

    /// The space above and below the text.
    private static let edgeSpace: CGFloat = 2

    /// The tag's text.
    internal let text: String

    /// The tag.
    internal var body: some View {
        Text(verbatim: text)
            .font(.cardContext)
            .foregroundStyle(Color.accentColor)
            .padding(.horizontal, Self.sideSpace)
            .padding(.vertical, Self.edgeSpace)
            .overlay {
                RoundedRectangle(cornerRadius: Self.radius)
                    .strokeBorder(Color.accentColor, lineWidth: Self.border)
            }
    }
}
