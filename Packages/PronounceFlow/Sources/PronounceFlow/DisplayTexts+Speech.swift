import Foundation

// swift-format's NoAccessLevelOnExtensionDeclaration keeps the access on each member.
/// The texts of speech (`06` §6), each a key of the app's String Catalog (REQ-UI-4).
extension DisplayTexts {  // swiftlint:disable:this extension_access_modifier
    /// D-336: the name of the Listen button, which shows only its icon.
    public static var listen: LocalizedStringResource {
        LocalizedStringResource(
            "Listen", comment: "D-336: the name of the button that speaks a pronunciation")
    }

    /// D-341: the Debug-only Settings row and the screen of the Speech check.
    public static var speechCheck: LocalizedStringResource {
        LocalizedStringResource(
            "Speech check", comment: "D-341: the Debug-only Settings row and its screen")
    }
}
