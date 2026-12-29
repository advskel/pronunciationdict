import PronounceKit

/// An entry that the merge's last step spells with an accent or without one, as English text does
/// (REQ-MRG-8, REQ-OUT-2, D-508, D-512).
internal struct AccentChange: Sendable, Hashable {
    /// Why an entry is spelled otherwise.
    internal enum Reason: String, Sendable, CaseIterable {
        /// A name whose letters without the accent are an everyday word, which had lost it (D-455).
        case everydayWord = "its letters are an everyday word"

        /// The word frequency list has the accented spelling at least as often as the plain one.
        case frequent = "more common with it"

        /// The word frequency list has the plain spelling more than four times as often.
        case rareAccent = "seldom written with it"

        /// A source gives the accented spelling, and it is at least a quarter as common.
        case sourced = "a source has it, and it is common"

        /// The accent tells one use of a split word from the others.
        case splitWord = "it tells two words apart"

        /// The marks with which a library ties two letters of a romanization (D-521).
        case ties = "a library's ties"

        /// The marks of a Chinese name's tones.
        case tones = "tone marks"
    }

    /// The kind of the entry.
    internal let kind: EntryKind

    /// Its spelling before.
    internal let before: String

    /// Its spelling now.
    internal let spelling: String

    /// Why.
    internal let reason: Reason

    /// Makes a change.
    ///
    /// - Parameters:
    ///   - entry: The entry before.
    ///   - spelling: Its spelling now.
    ///   - reason: Why.
    internal init(_ entry: Entry, as spelling: String, since reason: Reason) {
        kind = entry.kind
        before = entry.spelling
        self.spelling = spelling
        self.reason = reason
    }

    /// Changes as the text of a file, in their order.
    ///
    /// - Parameter changes: The changes.
    /// - Returns: The text, with a line of column names.
    internal static func text(_ changes: [Self]) -> String {
        let lines = changes.map { change in
            [change.kind.code, change.before, change.spelling, change.reason.rawValue]
        }
        return ([["kind", "before", "now", "why"]] + lines)
            .map { $0.joined(separator: "\t") + "\n" }.joined()
    }
}
