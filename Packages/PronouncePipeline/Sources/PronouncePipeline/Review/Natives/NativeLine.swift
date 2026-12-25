/// A line of the review's list `natives`, asked or hidden (REQ-REV-16): a name with the native
/// spellings that only Wikidata gives it.
internal struct NativeLine: ReviewLine {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `forms`.
        case forms = "forms"

        /// `hidden`.
        case expected = "hidden"

        /// `name`.
        case name = "name"
    }

    /// The letters that number the spellings, as many as a name can have (P-ENT-8, P-ENT-9).
    internal static let letters = Array("abcdefghi")

    /// The name.
    internal let name: String

    /// The spellings.
    internal let forms: [NativeSubject]

    /// The letters that a right answer names, for a hidden line: none, or the planted one's.
    internal var expected: [Int]?  // swiftlint:disable:this discouraged_optional_collection

    /// The name.
    internal var subject: String { name }

    /// Whether it is hidden.
    internal var isHidden: Bool { expected != nil }

    /// The sort of a hidden line.
    internal var hiddenGroup: String {
        (expected?.isEmpty == false ? HiddenSort.planted : HiddenSort.settled).rawValue
    }

    /// What names the line's spellings.
    internal var fingerprint: String {
        forms.map { $0.identity(of: name) }.joined(separator: "\n")
    }

    /// The line as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        let told = zip(Self.letters, forms).map { "\($0) \($1.text)" }
        return ([String(number), name] + told).joined(separator: PipelineConstants.lineSeparator)
    }

    /// Judges an answer.
    ///
    /// - Parameter answer: The answer.
    /// - Returns: The verdict.
    internal func verdict(on answer: NativeAnswerLine) -> ReviewVerdict<NativeAnswer> {
        guard answer.wrong.allSatisfy(forms.indices.contains) else {
            return .failed
        }
        guard let expected else {
            return .kept(
                NativeAnswer(name: name, forms: forms, wrong: answer.wrong.sorted()))
        }
        return Set(expected) == Set(answer.wrong) ? .right : .wrong
    }
}
