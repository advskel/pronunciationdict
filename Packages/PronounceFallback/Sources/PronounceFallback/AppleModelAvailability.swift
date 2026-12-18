/// Whether Apple's on-phone model can answer now, and if not, why (REQ-FB-3, REQ-FB-5).
///
/// Every reason but `available` means the engine is skipped silently (REQ-FB-5).
public enum AppleModelAvailability: Sendable, Hashable, CaseIterable {
    /// Apple Intelligence is turned off in Settings, which turns the model off (D-50).
    case appleIntelligenceOff

    /// The model can answer.
    case available

    /// The phone cannot run Apple Intelligence.
    case deviceNotEligible

    /// The model is not ready yet, such as while it downloads.
    case modelNotReady

    /// A reason a later system gives that this version does not know.
    case otherReason

    /// The phone runs a system older than P-VER-3 (REQ-ARCH-7).
    case systemTooOld
}
