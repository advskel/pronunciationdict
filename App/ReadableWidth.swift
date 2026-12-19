import SwiftUI

/// Keeps a scrolling list to the system's readable content width, so a line on a wide iPad
/// screen stays as long as the system thinks easy to read (REQ-UI-3).
internal struct ReadableWidth: ViewModifier {
    /// The room on each side outside the readable width; none on an iPhone.
    @State private var margin: CGFloat = 0

    /// The view, with its scrolling content inset to the readable width.
    ///
    /// - Parameter content: The view.
    /// - Returns: The inset view.
    internal func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .background {
                ReadableGuide(margin: $margin)
                    .accessibilityHidden(true)
            }
    }
}
