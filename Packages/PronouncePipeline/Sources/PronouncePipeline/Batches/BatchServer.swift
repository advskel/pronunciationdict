import Foundation

/// The requests about batches, each signed with the owner's sign-in (REQ-GEN-16).
internal struct BatchServer: Sendable {
    /// Sends a request and gives the answer with its status.
    internal typealias Send = @Sendable (URLRequest) async throws -> (Data, Int)

    /// What the server says when it refuses a request.
    private struct Refusal: Decodable {
        /// The error.
        let error: RefusalDetail
    }

    /// The error of a refusal.
    private struct RefusalDetail: Decodable {
        /// Its words.
        let message: String
    }

    /// The statuses among the refusals that only ask to wait.
    private enum Passing: Int {
        /// The request took too long.
        case timeout = 408

        /// Another request is in the way.
        case conflict = 409

        /// Too many requests.
        case tooMany = 429
    }

    /// Reads the server's answers, whose names have small letters and underscores.
    internal static var decoder: JSONDecoder {
        let made = JSONDecoder()
        made.keyDecodingStrategy = .convertFromSnakeCase
        return made
    }

    /// The statuses of a request that did what it should.
    private static let goodStatuses = 200..<300

    /// The statuses of a request that is refused for what it is.
    private static let refusedStatuses = 400..<500

    /// The batches looked through for one whose making had no answer.
    private static let recentCount = 100

    /// The seconds a request may take, long since a batch of 500 calls is some megabytes.
    private static let seconds = 600.0

    /// The characters of a batch's ID, which stands in an address and a file's name.
    private static let idCharacters = Set(
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")

    /// Gives a token.
    internal let token: @Sendable () throws(BatchError) -> String

    /// Sends a request.
    internal let send: Send

    /// Sends a request over the network.
    ///
    /// - Parameter request: The request.
    /// - Returns: The answer and its status.
    /// - Throws: An error of the network.
    internal static func overNetwork(_ request: URLRequest) async throws -> (Data, Int) {
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    /// Whether an ID can stand in an address and a file's name.
    ///
    /// - Parameter batchID: The ID.
    /// - Returns: True when it has only letters, digits, and the two signs.
    internal static func isID(_ batchID: String) -> Bool {
        !batchID.isEmpty && idCharacters.isSuperset(of: batchID)
    }

    /// Makes a batch.
    ///
    /// - Parameter calls: Its calls.
    /// - Returns: The batch.
    /// - Throws: `BatchError`; after `.unclear` the batch may have been made.
    internal func make(_ calls: [BatchCall]) async throws(BatchError) -> BatchState {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        guard let body = try? encoder.encode(BatchBody(requests: calls.map(\.body))) else {
            throw .refused("the batch cannot be written as JSON")
        }
        return try read(BatchState.self, from: try await ask("", body: body))
    }

    /// Looks at a batch.
    ///
    /// - Parameter batchID: Its ID.
    /// - Returns: Where it is.
    /// - Throws: `BatchError`.
    internal func state(of batchID: String) async throws(BatchError) -> BatchState {
        try read(BatchState.self, from: try await ask("/\(batchID)", body: nil))
    }

    /// The results of a batch that has ended.
    ///
    /// - Parameter batchID: Its ID.
    /// - Returns: The file, a result a line.
    /// - Throws: `BatchError`.
    internal func results(of batchID: String) async throws(BatchError) -> Data {
        try await ask("/\(batchID)/results", body: nil)
    }

    /// The newest batches of the account.
    ///
    /// - Returns: The batches, the newest first.
    /// - Throws: `BatchError`.
    internal func recent() async throws(BatchError) -> [BatchState] {
        let page = try await ask("?limit=\(Self.recentCount)", body: nil)
        return try read(BatchState.Page.self, from: page).data
    }

    /// Reads an answer.
    ///
    /// - Parameters:
    ///   - type: What it holds.
    ///   - data: The answer.
    /// - Returns: What it holds.
    /// - Throws: `BatchError.unclear` when it is something else.
    private func read<Answer: Decodable>(_ type: Answer.Type, from data: Data)
        throws(BatchError) -> Answer
    {
        do {
            return try Self.decoder.decode(type, from: data)
        } catch {
            throw .unclear("the server's answer cannot be read")
        }
    }

    /// Sends one request.
    ///
    /// - Parameters:
    ///   - path: What follows the address of the batches.
    ///   - body: The body, for a request that makes something.
    /// - Returns: The answer.
    /// - Throws: `BatchError`.
    private func ask(_ path: String, body: Data?) async throws(BatchError) -> Data {
        guard let url = URL(string: PipelineConstants.batchAddress + path) else {
            throw .refused("no address: \(path)")
        }
        var request = URLRequest(url: url, timeoutInterval: Self.seconds)
        request.httpMethod = body == nil ? "GET" : "POST"
        request.httpBody = body
        request.setValue("Bearer \(try token())", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(PipelineConstants.batchVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue(PipelineConstants.batchSignInFeature, forHTTPHeaderField: "anthropic-beta")
        let answer: Data
        let status: Int
        do {
            (answer, status) = try await send(request)
        } catch {
            throw .unclear("the server was not reached: \(error.localizedDescription)")
        }
        guard !Self.goodStatuses.contains(status) else {
            return answer
        }
        let words = (try? Self.decoder.decode(Refusal.self, from: answer))?.error.message
        let reason = "status \(status), \"\(words ?? "no words")\""
        if Self.refusedStatuses.contains(status), Passing(rawValue: status) == nil {
            throw .refused(reason)
        }
        throw .unclear(reason)
    }
}
