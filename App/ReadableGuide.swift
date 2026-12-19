import SwiftUI

/// A view that measures UIKit's readable content guide, which SwiftUI does not offer
/// (REQ-UI-3).
internal struct ReadableGuide: UIViewRepresentable {
    /// Where the room on each side outside the readable width goes.
    @Binding internal var margin: CGFloat

    /// Makes the probe, which reports to the margin, keeping only a change, so layout does not
    /// loop.
    ///
    /// - Returns: The probe.
    internal func makeUIView(context _: Context) -> ReadableProbe {
        let probe = ReadableProbe()
        probe.isUserInteractionEnabled = false
        let binding = $margin
        probe.report = { value in
            let rounded = value.rounded()
            if binding.wrappedValue != rounded {
                Task { @MainActor in binding.wrappedValue = rounded }
            }
        }
        return probe
    }

    /// Changes nothing: the probe reports on its own after each layout.
    internal func updateUIView(_: ReadableProbe, context _: Context) {
        // Nothing to update.
    }
}
