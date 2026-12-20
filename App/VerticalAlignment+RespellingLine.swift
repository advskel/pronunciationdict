import SwiftUI

/// The line a pronunciation's Listen button sits on: its respelling's (D-335).
extension VerticalAlignment {
    /// The guide's identifier, which defaults to a view's center.
    private enum RespellingLine: AlignmentID {
        /// A view's center, where no view sets the guide.
        ///
        /// - Parameter context: The view's dimensions.
        /// - Returns: Its center.
        static func defaultValue(in context: ViewDimensions) -> CGFloat {
            context[VerticalAlignment.center]
        }
    }

    /// The center of a pronunciation's respelling line.
    internal static let respellingLine = Self(RespellingLine.self)
}
