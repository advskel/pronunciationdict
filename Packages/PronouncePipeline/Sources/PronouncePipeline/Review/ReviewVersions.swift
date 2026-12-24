/// The two versions that a second reviewer chooses between, and what the choice is about, in words
/// (REQ-REV-10).
///
/// Nothing here says which is today's.
internal struct ReviewVersions {
    /// What stands between the meanings of `about`.
    private static let separator = "; "

    /// What stands between the numbers of an order.
    private static let then = ", then "

    /// What the line of the spelling tells.
    internal let question: OrderQuestion

    /// The list whose answer proposes the changes.
    internal let list: ReviewList

    /// A question about a change.
    ///
    /// - Parameters:
    ///   - about: What the change is about.
    ///   - today: Today's version.
    ///   - proposed: The version proposed.
    ///   - place: The meaning's place, where neither version tells which one it is.
    /// - Returns: The question.
    private func proposal(about: String, today: String, proposed: String, place: Int? = nil)
        -> ReviewProposal
    {
        ReviewProposal(
            list: list.rawValue,
            subject: question.spelling,
            about: about.replacing("|", with: "/"),
            today: today,
            proposed: proposed,
            popularity: question.popularity,
            // What the change depends on: not the descriptions of the meanings.
            basis: question.fingerprint + (place.map { " \($0)" } ?? "")
        )
    }

    /// A meaning's name and sounds.
    ///
    /// - Parameter meaning: The meaning.
    /// - Returns: The text, such as "Word · noun, said /ˈædɹɛs/".
    private func named(_ meaning: ReviewMeaning) -> String {
        "\(meaning.text(isMarked: true)), said \(said(meaning))"
    }

    /// A meaning's sounds.
    ///
    /// - Parameter meaning: The meaning.
    /// - Returns: The text.
    private func said(_ meaning: ReviewMeaning) -> String {
        meaning.sounds.map { "/\(question.sounds[$0])/" }.joined(separator: " or ")
    }

    /// Asks about another order.
    ///
    /// - Parameters:
    ///   - today: The places of the first meanings today.
    ///   - proposed: Those of the answer.
    /// - Returns: The question.
    internal func order(today: [Int], proposed: [Int]) -> ReviewProposal {
        let words = { (places: [Int]) in
            places.map { String(question.number(of: $0)) }.joined(separator: Self.then)
        }
        return proposal(
            about: "which order, what most Americans mean first? "
                + question.text(separator: Self.separator),
            today: words(today),
            proposed: words(proposed)
        )
    }

    /// Asks about another first sound of a meaning.
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - today: Its first sound today.
    ///   - proposed: The answer's.
    /// - Returns: The question.
    internal func sound(_ meaning: ReviewMeaning, today: String, proposed: String)
        -> ReviewProposal
    {
        let number = question.number(of: meaning.place)
        return proposal(
            about: "how do most Americans say meaning \(number)? "
                + question.text(separator: Self.separator),
            today: "\(number) is said /\(today)/",
            proposed: "\(number) is said /\(proposed)/"
        )
    }

    /// Asks about a pronunciation that the second reviewer of a doubtful one writes (REQ-REV-15).
    ///
    /// The question leaves the spelling's sounds out: only ours stands among them, which would tell
    /// which version is today's.
    ///
    /// - Parameters:
    ///   - meaning: The meaning.
    ///   - today: Ours.
    ///   - proposed: The reviewer's.
    /// - Returns: The question.
    internal func pronunciation(_ meaning: ReviewMeaning, today: String, proposed: String)
        -> ReviewProposal
    {
        let number = question.number(of: meaning.place)
        return proposal(
            about: "how do most Americans say meaning \(number)? "
                + "\(number) \(meaning.text(isMarked: true))",
            today: "\(number) is said /\(today)/",
            proposed: "\(number) is said /\(proposed)/"
        )
    }

    /// Asks about a fix.
    ///
    /// - Parameters:
    ///   - fix: The fix.
    ///   - meaning: The meaning as it is.
    ///   - isOneOfSeveral: Whether the answer leaves out more than one meaning.
    /// - Returns: The question.
    internal func fix(_ fix: ReviewFix, of meaning: ReviewMeaning, isOneOfSeveral: Bool)
        -> ReviewProposal
    {
        guard !fix.isGone else {
            return proposal(
                about: "can the spelling mean this? \(named(meaning))",
                today: "it can mean this",
                proposed: "it does not mean this",
                place: isOneOfSeveral ? meaning.place : nil
            )
        }
        return proposal(
            about: "which tells rightly what is said \(said(meaning))?",
            today: meaning.text(isMarked: false),
            proposed: meaning.fixed(by: fix).text(isMarked: false)
        )
    }

    /// Asks about a meaning to add.
    ///
    /// - Parameter addition: The meaning.
    /// - Returns: The question.
    internal func addition(_ addition: ReviewAddition) -> ReviewProposal {
        let meaning = ReviewMeaning(
            place: 0,
            kind: addition.kind,
            spelling: "",
            sense: [],
            context: addition.series ?? "",
            detail: addition.detail,
            isDetailFromAI: false,
            sounds: []
        )
        return proposal(
            about: "is a meaning missing that most readers would look for? "
                + question.text(separator: Self.separator),
            today: "none is missing",
            proposed: "this is missing: \(meaning.text(isMarked: true)), said /\(addition.ipa)/"
        )
    }

    /// Asks about an explainer (REQ-REV-13).
    ///
    /// - Parameters:
    ///   - text: The explainer.
    ///   - meaning: The use it explains.
    /// - Returns: The question.
    internal func explainer(_ text: String, of meaning: ReviewMeaning) -> ReviewProposal {
        let number = question.number(of: meaning.place)
        return proposal(
            about: "do these words tell use \(number) from the others? "
                + question.text(separator: Self.separator),
            today: "\(number) without them",
            proposed: "\(number): \(meaning.text(isMarked: true)) (\(text))"
        )
    }
}
