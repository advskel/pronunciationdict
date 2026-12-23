import SwiftUI

/// A card's spelling, large, and smaller when it is too long for one line, so that few words break
/// across two (REQ-UI-27, REQ-A11Y-2, D-441).
internal struct SpellingText: View {
    /// The spelling.
    internal let spelling: String

    /// The spelling at the first size that fits, or on several lines at the last.
    internal var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(Font.cardSpellings, id: \.self) { font in
                // REQ-SEC-4: dictionary text is shown as plain text only.
                Text(verbatim: spelling)
                    .font(font)
            }
        }
    }
}
