import Foundation

/// The attribute that names a part of the native line, for the screen to style (REQ-UI-11).
public enum NativePartAttribute: AttributedStringKey {
    /// The part.
    public typealias Value = DisplayTexts.NativePart

    /// The attribute's name.
    public static let name = "NativePart"
}
