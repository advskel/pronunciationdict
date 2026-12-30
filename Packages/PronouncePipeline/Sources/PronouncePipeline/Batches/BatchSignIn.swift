import Foundation

/// The owner's browser sign-in with the server, which the tool `ant` keeps: no key is made or
/// stored, and the token is only in memory (REQ-GEN-16, REQ-SEC-1, D-532).
internal struct BatchSignIn: Sendable {
    /// The program: `ant`, found on the path, or a path.
    internal let program: String

    /// A token that is good for some minutes; `ant` renews it when it has run out.
    ///
    /// - Returns: The token.
    /// - Throws: `BatchError.refused` when nobody is signed in or the program is missing.
    internal func token() throws(BatchError) -> String {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = [program, "auth", "print-credentials", "--access-token"]
        process.standardOutput = output
        // Never shown: what it says could hold a part of a secret.
        process.standardError = FileHandle.nullDevice
        let data: Data?
        do {
            try process.run()
            data = try output.fileHandleForReading.readToEnd()
        } catch {
            throw .refused("\(program) cannot be started: \(error.localizedDescription)")
        }
        process.waitUntilExit()
        let token = data.flatMap { String(bytes: $0, encoding: .utf8) }?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard process.terminationStatus == 0, let token, !token.isEmpty,
            !token.contains(where: \.isWhitespace)
        else {
            throw .refused("nobody is signed in: run `\(program) auth login`, then this again")
        }
        return token
    }
}
