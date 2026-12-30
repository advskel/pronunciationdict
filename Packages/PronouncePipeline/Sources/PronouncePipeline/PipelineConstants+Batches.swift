/// The parameters of the calls that API credits pay for (REQ-GEN-16, P-GEN-15, D-532).
extension PipelineConstants {
    /// P-GEN-15: the calls in one batch at most.
    internal static let batchCallsAtOnce = 500

    /// P-GEN-15: the seconds between two looks at the batches under way.
    internal static let batchPollSeconds = 60

    /// The seconds in which the calls of one moment come together in one batch.
    internal static let batchGatherSeconds = 5

    /// P-GEN-15: the failed requests in a row after which a run stops, half an hour's worth.
    internal static let batchMostFailures = 30

    /// P-GEN-15: the dollars for a million tokens that Claude Sonnet 5.6 reads in a batch.
    private static let batchNamesInput = 1.0

    /// P-GEN-15: the dollars for a million tokens that it writes.
    private static let batchNamesOutput = 5.0

    /// P-GEN-15: the dollars for a million tokens that Claude Opus 5.6 reads in a batch.
    private static let batchPeopleInput = 2.0

    /// P-GEN-15: the dollars for a million tokens that it writes.
    private static let batchPeopleOutput = 10.0

    /// P-GEN-15: the prices of a batch, half of the usual ones, by the model's ID.
    internal static let batchPrices = [
        directNamesModel: BatchPrice(input: batchNamesInput, output: batchNamesOutput),
        directPeopleModel: BatchPrice(input: batchPeopleInput, output: batchPeopleOutput),
    ]

    /// P-GEN-15: the most tokens a call may write for each name, of which 30 to 35 were measured.
    internal static let batchTokensPerName = 48

    /// P-GEN-15: the same for a whole name of a person, 63 measured.
    internal static let batchTokensPerPerson = 90

    /// P-GEN-15: the tokens a call of names may write besides, to think.
    internal static let batchSpareTokensForNames = 2_000

    /// P-GEN-15: the same for a call of people, whose model thinks more.
    internal static let batchSpareTokensForPeople = 8_000

    /// P-GEN-15: the bytes of a question that make a token, as few as rare names were found to.
    internal static let batchBytesPerToken = 1.5

    /// The batches sent and their results, which no run pays for twice.
    internal static let batchFolder = "\(directListFolder)/batches"

    /// The server's address of the batches.
    internal static let batchAddress = "https://api.anthropic.com/v1/messages/batches"

    /// The version of the server's interface that the requests are written for.
    internal static let batchVersion = "2026-10-21"

    /// What lets a browser sign-in's token be used where a key would be.
    internal static let batchSignInFeature = "oauth-2025-04-20"
}
