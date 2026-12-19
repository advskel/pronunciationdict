import SwiftSyntax

/// Finds calls whose first argument has no label and is a string literal, such as
/// `Text("Hello")`, among calls of the names it is given (REQ-UI-4).
internal final class LiteralTextFinder: SyntaxVisitor {
    /// Each call found, as written.
    internal private(set) var found: [String] = []

    /// The names of the calls looked at.
    private let calls: Set<String>

    /// Makes a finder.
    ///
    /// - Parameter calls: The names of the calls whose text the screen shows.
    internal init(calls: Set<String>) {
        self.calls = calls
        super.init(viewMode: .sourceAccurate)
    }

    /// Notes a call of one of the names whose first argument is an unlabeled literal.
    ///
    /// - Parameter node: The call.
    /// - Returns: Visit the call's arguments too.
    override internal func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        let name =
            node.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text
            ?? node.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
        if let name, calls.contains(name), let first = node.arguments.first, first.label == nil,
            first.expression.is(StringLiteralExprSyntax.self)
        {
            found.append(node.trimmedDescription)
        }
        return .visitChildren
    }

    /// Nothing to release.
    deinit {
        // Nothing to release.
    }
}
