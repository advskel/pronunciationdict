/// What is wrong with a record (REQ-REC-1, REQ-REC-3).
public enum RecordProblem: Error, Sendable, Hashable {
    /// A blank line within a file (REQ-REC-3).
    case blankLine

    /// Text that holds a line break or another control character (REQ-REC-3).
    case controlCharacter

    /// The same pronunciation twice in one record: the same `ipa` and `lang` (REQ-REC-3).
    case duplicatePronunciation(String)

    /// The same tag twice on one pronunciation (REQ-REC-3).
    case duplicateTag(String)

    /// A spelling whose search key is empty (REQ-REC-3, REQ-KEY-2).
    case emptySearchKey

    /// Empty text (REQ-REC-3).
    case emptyText

    /// A rule of `04` §1 (REQ-REC-1).
    case entry(EntryError)

    /// A label a record may not carry: only `local`, `self`, and `original` (`04` §2).
    case labelNotAllowed(String)

    /// A `lang` that is not a well-formed BCP 47 tag in its canonical case (REQ-REC-3).
    case malformedLanguage(String)

    /// A required field is absent (`04` §2).
    case missingField

    /// A line that is not one JSON object (REQ-REC-3).
    case notOneObject

    /// A field whose value is null (REQ-REC-3).
    case nullValue

    /// Text with a space at either end (REQ-REC-3).
    case paddedText

    /// `reviewed` false on an override line, which is hand-checked (REQ-ENT-3).
    case reviewedFalseInOverride

    /// A field the table of `04` §2 does not list (REQ-REC-3).
    case unknownField

    /// A kind that P-ENT-1 does not list.
    case unknownKind(String)

    /// A tag that P-ENT-3 does not list.
    case unknownTag(String)

    /// A value of the wrong JSON type (REQ-REC-3).
    case wrongType
}
