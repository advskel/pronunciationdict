internal import SwiftSyntax

/// One pass over a source file that collects every breach of the doc-comment rule (REQ-DEV-4).
///
/// Every declaration outside a function body needs a doc comment (D-55). A function, an
/// initializer, or a subscript also needs an entry for each parameter, for its return value, and
/// for the errors it throws. A test named for a requirement ID is exempt (D-38, D-52).
internal struct DocCommentScan {
    /// The kinds of declaration that need a doc comment, with the word for each in a finding.
    private static let documentedKinds: [SyntaxKind: String] = [
        .actorDecl: "actor",
        .associatedTypeDecl: "associated type",
        .classDecl: "class",
        .deinitializerDecl: "deinitializer",
        .enumCaseDecl: "enum case",
        .enumDecl: "enum",
        .extensionDecl: "extension",
        .functionDecl: "function",
        .initializerDecl: "initializer",
        .macroDecl: "macro",
        .operatorDecl: "operator",
        .precedenceGroupDecl: "precedence group",
        .protocolDecl: "protocol",
        .structDecl: "struct",
        .subscriptDecl: "subscript",
        .typeAliasDecl: "type alias",
        .variableDecl: "property",
    ]

    /// The kinds of node whose contents are a function body, where nothing needs a doc comment
    /// (D-55): the body of a function, an accessor, or a closure.
    private static let bodyKinds: Set<SyntaxKind> = [.accessorBlock, .closureExpr, .codeBlock]

    /// The ID a test's name starts with to be named for a requirement (D-52).
    private static var requirementID: some RegexComponent {
        #/^(REQ-[A-Z0-9]+-[0-9]+|[DA]-[0-9]+|P-[A-Z]+-[0-9]+)( |$)/#
    }

    /// The breaches found so far, in the file's order.
    internal private(set) var findings: [Finding] = []

    /// Turns a position in the file into a line and a column.
    private let converter: SourceLocationConverter

    /// The file's path, as it was given to the tool.
    private let path: String

    /// Prepares a pass over one file.
    ///
    /// - Parameters:
    ///   - path: The file's path, for the findings.
    ///   - tree: The parsed file.
    internal init(path: String, tree: SourceFileSyntax) {
        self.path = path
        converter = SourceLocationConverter(fileName: path, tree: tree)
    }

    /// Whether a declaration is a test named for a requirement ID (D-38, D-52).
    ///
    /// - Parameter node: The declaration.
    /// - Returns: `true` for a function marked `@Test` whose name starts with an ID.
    private static func isRequirementTest(_ node: Syntax) -> Bool {
        guard let function = node.as(FunctionDeclSyntax.self) else {
            return false
        }
        let isTest = function.attributes.contains { element in
            element.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "Test"
        }
        let name = function.name.text.trimmingCharacters(in: ["`"])
        return isTest && name.contains(requirementID)
    }

    /// Checks a node and everything under it, except function bodies.
    ///
    /// - Parameter node: The node to start from.
    internal mutating func scan(_ node: Syntax) {
        if Self.bodyKinds.contains(node.kind) {
            return
        }
        if let kind = Self.documentedKinds[node.kind], !Self.isRequirementTest(node) {
            check(node, kind: kind)
        }
        for child in node.children(viewMode: .sourceAccurate) {
            scan(child)
        }
    }

    /// Checks one declaration's doc comment.
    ///
    /// - Parameters:
    ///   - node: The declaration.
    ///   - kind: The word for the declaration's kind.
    private mutating func check(_ node: Syntax, kind: String) {
        let comment = DocComment(trivia: node.leadingTrivia)
        guard comment.hasText else {
            report("the \(kind) has no doc comment", at: node)
            return
        }
        guard comment.hasSummary else {
            report("the doc comment has no summary before its first entry", at: node)
            return
        }
        guard let signature = DeclarationSignature(node) else {
            return
        }
        for name in signature.parameters where !comment.parameters.contains(name) {
            report("the doc comment has no entry for the parameter '\(name)'", at: node)
        }
        for name in comment.parameters where !signature.parameters.contains(name) {
            report("the doc comment names a parameter '\(name)' that does not exist", at: node)
        }
        if signature.returnsValue, !comment.hasReturns {
            report("the doc comment has no 'Returns:' entry", at: node)
        }
        if signature.throwsError, !comment.hasThrows {
            report("the doc comment has no 'Throws:' entry", at: node)
        }
    }

    /// Records a breach.
    ///
    /// - Parameters:
    ///   - message: What is wrong.
    ///   - node: The declaration it is wrong in.
    private mutating func report(_ message: String, at node: Syntax) {
        let location = converter.location(for: node.positionAfterSkippingLeadingTrivia)
        findings.append(
            Finding(
                column: location.column,
                line: location.line,
                message: "\(message) (REQ-DEV-4)",
                path: path
            )
        )
    }
}
