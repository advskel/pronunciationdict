import SwiftUI

/// The colored tag of what a sound names, such as "Word · verb" (REQ-UI-10, REQ-UI-27, D-430):
/// filled for a card's first meaning, tinted for the others.
internal struct TagView: View {
    /// The corner's radius.
    private static let radius: CGFloat = 6

    /// The space at the text's sides.
    private static let sideSpace: CGFloat = 8

    /// The space above and below the text.
    private static let edgeSpace: CGFloat = 3

    /// P-UI-4: the accent's strength behind a tinted tag.
    private static let tint = 0.12

    /// The tag's text.
    internal let text: String

    /// Whether the tag is the card's first.
    internal let isFilled: Bool

    /// The appearance, light or dark.
    @Environment(\.colorScheme)
    private var appearance

    /// The text's color: on the filled tag white in light and black in dark, else the accent.
    private var textColor: Color {
        guard isFilled else {
            return .accentColor
        }
        return appearance == .dark ? .black : .white
    }

    /// The color behind the text.
    private var fill: Color {
        isFilled ? .accentColor : .accentColor.opacity(Self.tint)
    }

    /// The tag.
    internal var body: some View {
        Text(verbatim: text)
            .font(.subheadline.bold())
            .foregroundStyle(textColor)
            .padding(.horizontal, Self.sideSpace)
            .padding(.vertical, Self.edgeSpace)
            .background(fill, in: .rect(cornerRadius: Self.radius))
    }
}
