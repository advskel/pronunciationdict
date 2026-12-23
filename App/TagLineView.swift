import SwiftUI

/// A tag and what stands beside it, or at accessibility sizes under it (REQ-UI-10, REQ-A11Y-2).
internal struct TagLineView: View {
    /// The tag's text.
    internal let tag: String

    /// What stands beside the tag, if anything does.
    internal let title: String?

    /// The text size, which at accessibility sizes puts the title under the tag (REQ-A11Y-2).
    @Environment(\.dynamicTypeSize)
    private var typeSize

    /// The tag and the title.
    internal var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        layout {
            TagView(text: tag)
            if let title {
                // REQ-SEC-4: dictionary text is shown as plain text only.
                Text(verbatim: title)
            }
        }
    }
}
