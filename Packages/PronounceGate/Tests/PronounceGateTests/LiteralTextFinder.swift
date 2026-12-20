import SwiftSyntax

/// Finds calls that show text straight from a string literal, such as `Text("Hello")` or
/// `Text(isOn ? "On" : "Off")`, among calls of the names it is given (REQ-UI-4, R4-21).
///
/// A call's text arguments are its first argument when that has no label, and any argument with
/// a label of `textLabels`, such as `searchable(text:prompt:)`'s `prompt`. A text argument counts
/// when a string literal stands anywhere in it, outside a closure or another call.
internal final class LiteralTextFinder: SyntaxVisitor {
    /// The labels of arguments that are text the screen shows wherever they stand.
    private static let textLabels: Set<String> = ["prompt", "placeholder"]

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

    /// Whether a string literal stands in an expression, outside a closure or another call.
    ///
    /// - Parameter node: The expression, or a part of it.
    /// - Returns: True when it holds a literal.
    private static func holdsLiteral(_ node: Syntax) -> Bool {
        if node.is(StringLiteralExprSyntax.self) {
            return true
        }
        if node.is(ClosureExprSyntax.self) || node.is(FunctionCallExprSyntax.self)
            || node.is(SubscriptCallExprSyntax.self)
        {
            return false
        }
        return node.children(viewMode: .sourceAccurate).contains { holdsLiteral($0) }
    }

    /// Notes a call of one of the names whose text argument holds a literal.
    ///
    /// - Parameter node: The call.
    /// - Returns: Visit the call's arguments too.
    override internal func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        let name =
            node.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text
            ?? node.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
        guard let name, calls.contains(name) else {
            return .visitChildren
        }
        let textArguments = node.arguments.enumerated().filter { index, argument in
            guard let label = argument.label?.text else {
                return index == 0
            }
            return Self.textLabels.contains(label)
        }
        if textArguments.contains(where: { Self.holdsLiteral(Syntax($0.element.expression)) }) {
            found.append(node.trimmedDescription)
        }
        return .visitChildren
    }

    /// Nothing to release.
    deinit {
        // Nothing to release.
    }
}
