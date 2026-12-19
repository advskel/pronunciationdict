import SwiftUI

/// The readable width, as a modifier of any view (REQ-UI-3).
extension View {
    /// Keeps the view's scrolling content to the system's readable width (REQ-UI-3).
    ///
    /// - Returns: The view.
    internal func readableContentWidth() -> some View {
        modifier(ReadableWidth())
    }
}
