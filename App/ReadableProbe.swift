import UIKit

/// A view that reports, after each layout, the room on each side outside its readable content
/// guide (REQ-UI-3).
internal final class ReadableProbe: UIView {
    /// Told the room on each side outside the readable width.
    internal var report: ((CGFloat) -> Void)?

    /// Reports the room after each layout.
    override internal func layoutSubviews() {
        super.layoutSubviews()
        let guide = readableContentGuide.layoutFrame
        let room = max(0, min(guide.minX, bounds.maxX - guide.maxX) - layoutMargins.left)
        report?(room)
    }

    /// Nothing to release.
    deinit {
        // Nothing to release.
    }
}
