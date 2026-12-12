// `exit` comes from Darwin, and the file does not compile without the import. SwiftLint's analyzer
// takes it for an unused one all the same.
internal import Darwin  // swiftlint:disable:this unused_import

// The system calls `main()`, which SwiftLint's analyzer cannot see, so it takes the declaration
// for an unused one.

/// The entry point of `pronounce-gate`.
@main
internal enum GateTool {
    /// Runs the command named on the command line, prints its lines, and exits with its status.
    internal static func main() {  // swiftlint:disable:this unused_declaration
        let arguments = Array(CommandLine.arguments.dropFirst())
        let outcome = GateCommand(runner: ProcessCommandRunner()).run(arguments: arguments)
        for line in outcome.lines {
            print(line)
        }
        exit(outcome.status)
    }
}
