internal import SwiftParser
internal import SwiftSyntax

/// The doc-comment checker (REQ-DEV-4, D-51): it finds what the two linters cannot see.
internal enum DocCommentChecker {
    /// Checks one source file.
    ///
    /// - Parameters:
    ///   - source: The file's text.
    ///   - path: The file's path, for the findings.
    /// - Returns: Every breach of the doc-comment rule, in the file's order.
    internal static func findings(in source: String, path: String) -> [Finding] {
        let tree = Parser.parse(source: source)
        var scan = DocCommentScan(path: path, tree: tree)
        scan.scan(Syntax(tree))
        return scan.findings
    }
}
