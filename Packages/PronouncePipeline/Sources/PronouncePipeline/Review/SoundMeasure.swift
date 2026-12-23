import PronounceKit

/// How far the pronunciations that reviewers gave blind are from ours, by kind, by source, and by
/// popularity, and which of ours are doubtful (REQ-REV-14).
internal struct SoundMeasure: Sendable, Hashable {
    /// Which sources give our pronunciation.
    private enum SourceClass: String {
        /// The AI answers alone.
        case generated = "the AI answers only"

        /// One source family.
        case one = "one source family"

        /// Two source families or more.
        case several = "two source families or more"
    }

    /// How many pronunciations are at each distance, by what the report calls their group.
    internal private(set) var groups: [String: [SoundDistance: Int]] = [:]

    /// Our doubtful pronunciations.
    internal private(set) var doubtful: [DoubtfulSound] = []

    /// How many source families give a pronunciation, the AI answers left out.
    ///
    /// - Parameter pronunciation: The pronunciation.
    /// - Returns: The number.
    internal static func families(of pronunciation: Pronunciation) -> Int {
        Set(
            pronunciation.sources.filter { $0 != PipelineConstants.generated }
                .map { PipelineConstants.sourceProfiles[$0]?.family ?? $0.rawValue }
        )
        .count
    }

    /// Measures a reviewed spelling.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - answer: Its accepted answer; nil for a line of `say` that said nothing new, so that the
    ///     reviewer's pronunciation is ours.
    internal mutating func add(_ spelling: ReviewSpelling, answer: SpellingAnswer?) {
        guard spelling.list == .say, let first = spelling.firstSound, let ours = first.americanIPA,
            let kind = spelling.question.meanings.first?.kind
        else {
            return
        }
        let theirs = answer?.ipa.flatMap { try? AmericanIPA($0) }
        let distance =
            theirs.map { PronunciationScore(answer: $0, accepted: [ours]).distance } ?? .same
        let source: SourceClass =
            switch Self.families(of: first) {
            case 0:
                .generated

            case 1:
                .one

            default:
                .several
            }
        let from = PipelineConstants.reviewPopularFrom
        let popularity =
            spelling.question.popularity >= from
            ? "popularity \(from) or more" : "popularity under \(from)"
        for group in ["all", "kind \(kind)", source.rawValue, popularity] {
            groups[group, default: [:]][distance, default: 0] += 1
        }
    }

    /// Lists a doubtful pronunciation.
    ///
    /// - Parameters:
    ///   - doubt: The pronunciation, in one meaning.
    ///   - fate: What became of it.
    internal mutating func list(_ doubt: SoundDoubt, fate: SoundFate) {
        doubtful.append(
            DoubtfulSound(
                popularity: doubt.question.popularity,
                spelling: doubt.entry.spelling,
                kind: doubt.entry.kind.code,
                context: doubt.entry.context,
                ours: doubt.question.doubted,
                sources: doubt.sources.map(\.rawValue),
                reviewers: doubt.question.proposed ?? "",
                fate: fate
            ))
    }

    /// The doubtful pronunciations as the text of a file, the most popular first.
    ///
    /// - Returns: The text, with a line of column names.
    internal func doubtfulText() -> String {
        let ordered = doubtful.sorted { one, other in
            one.popularity == other.popularity
                ? one.line.precedesInCodePoints(other.line) : one.popularity > other.popularity
        }
        return ([DoubtfulSound.header] + ordered.map(\.line)).map { $0 + "\n" }.joined()
    }
}
