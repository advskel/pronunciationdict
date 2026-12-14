/// A mark added to a pronunciation's source names: only weak and hand-checked answers carry one
/// (REQ-UI-12, D-36, D-126).
public enum PronunciationFlag: Sendable, Hashable {
    /// The override list is among the sources: the small "Checked" mark.
    case checked

    /// An AI answer or an on-phone guess: "May be wrong", with a warning icon (D-130).
    case mayBeWrong
}
