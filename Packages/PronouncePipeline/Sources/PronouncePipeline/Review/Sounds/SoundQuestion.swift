/// What a line of the review's list `sounds` asks (REQ-REV-15): which pronunciations of one meaning
/// are right, when the first reviewer has called one of them into doubt.
internal struct SoundQuestion: Codable, Hashable, Sendable {
    /// What follows a pronunciation that only the guides give.
    private static let guideMark = " (guide)"

    /// The spelling.
    internal let spelling: String

    /// What the meaning is, in words, without a vertical bar.
    internal let about: String

    /// The pronunciations, in no order that a line shows.
    internal let sounds: [String]

    /// Those that only the guides give (REQ-MRG-3), whose authors asked or looked up how this very
    /// person, place, or thing is said.
    internal let guided: [String]

    /// Ours, which the first reviewer doubts or says otherwise.
    internal let doubted: String

    /// The first reviewer's own, given without having seen ours; nil where the reviewer only
    /// doubts ours.
    internal let proposed: String?

    /// The popularity of the spelling: the most popular are asked first.
    internal let popularity: Int

    /// What the question depends on besides its pronunciations: the fingerprint of the spelling's
    /// entries (REQ-REV-5), and which of them it is about.
    internal let basis: String

    /// What names the question for good: an accepted answer holds only while this is the same.
    internal var identity: String {
        ChunkSeed.digits(
            of: ([basis, doubted, proposed ?? ""] + sounds).joined(separator: "\u{1F}"),
            count: PipelineConstants.lookDigits)
    }

    /// The pronunciations in the line's order, by a seed from the question.
    internal var shown: [String] {
        var seed = ChunkSeed(text: identity)
        return sounds.shuffled(using: &seed)
    }

    /// The question as a subagent is given it.
    ///
    /// - Parameter number: Its number in the chunk, from 1.
    /// - Returns: The line.
    internal func line(number: Int) -> String {
        let told = shown.enumerated().map { place, ipa in
            "\(OrderQuestion.letter(place)) /\(ipa)/" + (guided.contains(ipa) ? Self.guideMark : "")
        }
        return ([String(number), spelling, about] + told)
            .joined(separator: PipelineConstants.lineSeparator)
    }

    /// The pronunciations that letters name.
    ///
    /// - Parameter letters: The letters.
    /// - Returns: The pronunciations, in the letters' order.
    /// - Throws: `ReviewAnswerError` for a letter the line lacks, or one given twice.
    internal func sounds(named letters: [String]) throws(ReviewAnswerError) -> [String] {
        let listed = shown
        let places = letters.compactMap { letter in
            listed.indices.first { OrderQuestion.letter($0) == letter }
        }
        guard places.count == letters.count, Set(places).count == places.count else {
            throw ReviewAnswerError(reason: "no sounds \(letters)")
        }
        return places.map { listed[$0] }
    }
}
