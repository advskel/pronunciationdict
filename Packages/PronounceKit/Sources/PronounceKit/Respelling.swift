/// The plain-letter respelling of a pronunciation, such as PEE-buh-dee, and which of its letters
/// have a line under them (REQ-RSP-5, D-443).
///
/// Only `RespellingConverter` makes one (REQ-RSP-6).
public struct Respelling: Sendable, Hashable {
    /// aɪ as it is written (REQ-RSP-4).
    private static let longI: Character = "ī"

    /// aɪ in a stressed syllable.
    private static let capitalLongI: Character = "Ī"

    /// What the voice reads as aɪ after a consonant.
    private static let longIAfterLetter = "igh"

    /// What the voice reads as aɪ where a syllable begins with it.
    private static let longIAlone = "eye"

    /// The respelling from its first letter to its last, a new run wherever the line under the
    /// letters starts or ends.
    public let runs: [RespellingRun]

    /// The letters alone, as copied text has them: THUH for *the* (D-443).
    public var text: String {
        runs.map(\.letters).joined()
    }

    /// The letters as VoiceOver is given them (REQ-A11Y-1, D-451).
    ///
    /// The system's voice passes over the bar of ī in most words and reads BĪK as "bik". It reads
    /// "igh" after a consonant and "eye" elsewhere as the sound: BIGHK, EYE-tuhm.
    public var spoken: String {
        var letters = ""
        for letter in text {
            let isAfterLetter = letters.last?.isLetter == true
            switch letter {
            case Self.longI:
                letters += isAfterLetter ? Self.longIAfterLetter : Self.longIAlone

            case Self.capitalLongI:
                letters += (isAfterLetter ? Self.longIAfterLetter : Self.longIAlone).uppercased()

            default:
                letters.append(letter)
            }
        }
        return letters
    }

    /// Makes a respelling, joining neighboring runs that are drawn the same way.
    ///
    /// - Parameter runs: The letters, in order.
    internal init(joining runs: [RespellingRun]) {
        self.runs = runs.reduce(into: []) { joined, run in
            if let last = joined.last, last.isUnderlined == run.isUnderlined {
                joined[joined.count - 1] = RespellingRun(
                    last.letters + run.letters, isUnderlined: run.isUnderlined)
            } else {
                joined.append(run)
            }
        }
    }
}
