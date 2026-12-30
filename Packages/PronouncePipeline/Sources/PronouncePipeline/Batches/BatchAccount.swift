import Foundation

/// Where the owner keeps what opens the account that pays: outside the repository, and read anew
/// for each request (REQ-GEN-16, REQ-SEC-1, D-532, D-533).
internal enum BatchAccount: Equatable, Sendable {
    /// An API key in the Mac's keychain, by its item's name.
    case keychain(item: String)

    /// A browser sign-in, which the program `ant` keeps and renews.
    case signIn(program: String)

    /// The program that gives the secret, with its arguments, none of them secret.
    private var command: [String] {
        switch self {
        case .keychain(let item):
            ["/usr/bin/security", "find-generic-password", "-s", item, "-w"]

        case .signIn(let program):
            [program, "auth", "print-credentials", "--access-token"]
        }
    }

    /// What the owner has to do when there is no secret.
    private var advice: String {
        switch self {
        case .keychain(let item):
            "the keychain gives no key: in a Terminal window of your own, run `security "
                + "add-generic-password -a \"$USER\" -s \(item) -w` and paste the key"

        case .signIn(let program):
            "nobody is signed in: run `\(program) auth login`, then this again"
        }
    }

    /// Reads the secret.
    ///
    /// - Returns: What a request carries.
    /// - Throws: `BatchError.refused`, with what to do and without what the program said, which
    ///   could hold a part of a secret.
    internal func credential() throws(BatchError) -> BatchCredential {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = command
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let data: Data?
        do {
            try process.run()
            data = try output.fileHandleForReading.readToEnd()
        } catch {
            throw .refused(advice)
        }
        process.waitUntilExit()
        let secret = data.flatMap { String(bytes: $0, encoding: .utf8) }?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard process.terminationStatus == 0, let secret, !secret.isEmpty,
            !secret.contains(where: \.isWhitespace)
        else {
            throw .refused(advice)
        }
        switch self {
        case .keychain:
            return .key(secret)

        case .signIn:
            return .token(secret)
        }
    }
}
