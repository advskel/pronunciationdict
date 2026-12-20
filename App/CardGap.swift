import SwiftUI

/// The gray band between two results: full width, in the system's secondary background, so the
/// cards stand clearly apart in light and dark mode (D-384).
internal struct CardGap: View {
    /// The band's height, in points (D-384).
    private static let height: CGFloat = 8

    /// The band, hidden from VoiceOver, which moves by the cards' headings (D-331).
    internal var body: some View {
        Color(uiColor: .secondarySystemBackground)
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .accessibilityHidden(true)
    }
}
