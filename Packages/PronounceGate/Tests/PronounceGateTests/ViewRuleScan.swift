import SwiftParser
import SwiftSyntax

/// Finds, in SwiftUI code, three ways a list row can draw or take taps other than as meant
/// (R4-35, R4-37, R4-38).
///
/// - A faint label: a button's or link's label drawn in a hierarchical style such as
///   `.secondary`, which inside a tinted button is the accent at part strength, under P-UI-1's
///   contrast (REQ-A11Y-3, REQ-UI-27). A label counts when it holds such a style, or names a
///   property or function of the same file that does.
/// - A shared-row button: a button that stands in a stack with other views, without a button
///   style; in a `List` it takes a tap anywhere on the row (REQ-UI-15).
/// - A narrow tap area: `.contentShape` on a view that does not first span the row's width, so
///   that only its text takes a tap (REQ-UI-17, D-335). An icon button that first widens its
///   own area with padding is meant to be narrow (REQ-UI-14, D-439).
internal enum ViewRuleScan {
    /// The calls whose label takes the accent color.
    private static let tintedCalls: Set<String> = ["Button", "Link"]

    /// The stacks whose views share one row.
    private static let stacks: Set<String> = ["VStack", "HStack"]

    /// The styles drawn as a part of the foreground's strength.
    private static let hierarchicalStyles: Set<String> = [
        ".secondary", ".tertiary", ".quaternary", ".quinary",
    ]

    /// Each faint button or link label in the code (R4-35).
    ///
    /// - Parameter source: Swift code.
    /// - Returns: Each such button or link, as written.
    internal static func faintLabels(in source: String) -> [String] {
        let tree = Syntax(Parser.parse(source: source))
        let faintNames = Set(declarations(in: tree).filter { holdsFaintStyle($0.body) }.map(\.name))
        return calls(in: tree).compactMap { call in
            guard let name = rootName(of: call), tintedCalls.contains(name),
                call.calledExpression.is(DeclReferenceExprSyntax.self)
            else {
                return nil
            }
            let modifiers = modifierCalls(around: call)
            let label = labelClosure(of: call, name: name).map(Syntax.init)
            let isFaint =
                modifiers.contains { isFaintStyle($0) }
                || label.map { closure in
                    holdsFaintStyle(closure)
                        || names(in: closure).contains(where: faintNames.contains)
                }
                    == true
            return isFaint ? call.trimmedDescription : nil
        }
    }

    /// Each button that shares a stack with other views and has no button style (R4-37).
    ///
    /// - Parameter source: Swift code.
    /// - Returns: Each such button, as written.
    internal static func sharedRowButtons(in source: String) -> [String] {
        let tree = Syntax(Parser.parse(source: source))
        return calls(in: tree).flatMap { call -> [String] in
            guard let name = rootName(of: call), stacks.contains(name),
                call.calledExpression.is(DeclReferenceExprSyntax.self),
                let closure = call.trailingClosure
            else {
                return []
            }
            let items = expressions(in: closure.statements)
            guard items.count > 1 else {
                return []
            }
            return items.compactMap { item in
                let chain = modifierChain(of: item)
                guard let root = chain.root, rootName(of: root) == "Button",
                    !chain.modifiers.contains("buttonStyle")
                else {
                    return nil
                }
                return item.trimmedDescription
            }
        }
    }

    /// Each `.contentShape` on a view that does not first span the row's width (R4-38), and is no
    /// icon with room around it (D-439).
    ///
    /// - Parameter source: Swift code.
    /// - Returns: Each such call, as written.
    internal static func narrowTapAreas(in source: String) -> [String] {
        let tree = Syntax(Parser.parse(source: source))
        return calls(in: tree).compactMap { call in
            guard let member = call.calledExpression.as(MemberAccessExprSyntax.self),
                member.declName.baseName.text == "contentShape"
            else {
                return nil
            }
            let frame = member.base?.as(FunctionCallExprSyntax.self)
            let isFrame =
                frame?.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
                == "frame"
            let spans =
                frame?.arguments.contains { argument in
                    argument.label?.text == "maxWidth"
                        && argument.expression.trimmedDescription == ".infinity"
                } == true
            let modifiers = member.base.map { modifierChain(of: $0).modifiers } ?? []
            let isIcon = modifiers.first == "padding" && modifiers.contains("labelStyle")
            return (isFrame && spans) || isIcon ? nil : call.trimmedDescription
        }
    }

    /// Every call in a piece of code.
    ///
    /// - Parameter node: The code.
    /// - Returns: Each call, outer calls before the calls inside them.
    private static func calls(in node: Syntax) -> [FunctionCallExprSyntax] {
        let own = node.as(FunctionCallExprSyntax.self).map { [$0] } ?? []
        return own + node.children(viewMode: .sourceAccurate).flatMap { calls(in: $0) }
    }

    /// The name a call starts from: `Button` for `Button { } label: { }` and for the modifiers
    /// written after it.
    ///
    /// - Parameter call: The call.
    /// - Returns: The name, or nil when the call starts from no name.
    private static func rootName(of call: FunctionCallExprSyntax) -> String? {
        if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self) {
            return reference.baseName.text
        }
        guard let base = call.calledExpression.as(MemberAccessExprSyntax.self)?.base,
            let inner = base.as(FunctionCallExprSyntax.self)
        else {
            return nil
        }
        return rootName(of: inner)
    }

    /// A view's modifiers and the call it starts from.
    ///
    /// - Parameter expression: A view, such as `Button { } label: { }.buttonStyle(.plain)`.
    /// - Returns: The first call and the names of the modifiers after it.
    private static func modifierChain(
        of expression: ExprSyntax
    ) -> (root: FunctionCallExprSyntax?, modifiers: [String]) {
        var modifiers: [String] = []
        var current = expression
        while let call = current.as(FunctionCallExprSyntax.self),
            let member = call.calledExpression.as(MemberAccessExprSyntax.self),
            let base = member.base
        {
            modifiers.append(member.declName.baseName.text)
            current = base
        }
        return (current.as(FunctionCallExprSyntax.self), modifiers)
    }

    /// The modifier calls written after a call.
    ///
    /// - Parameter call: The call, such as `Button(action: a) { }`.
    /// - Returns: Each modifier written after it, nearest first.
    private static func modifierCalls(around call: FunctionCallExprSyntax)
        -> [FunctionCallExprSyntax]
    {
        var found: [FunctionCallExprSyntax] = []
        var current = Syntax(call)
        while let member = current.parent?.as(MemberAccessExprSyntax.self),
            member.base.map(Syntax.init) == current,
            let modifier = member.parent?.as(FunctionCallExprSyntax.self)
        {
            found.append(modifier)
            current = Syntax(modifier)
        }
        return found
    }

    /// The closure that draws a button's or a link's label.
    ///
    /// - Parameters:
    ///   - call: The call.
    ///   - name: Its name, `Button` or `Link`.
    /// - Returns: The `label:` closure, or the trailing closure where that is the label: a link's,
    ///   or a button's whose action is an argument; nil otherwise.
    private static func labelClosure(
        of call: FunctionCallExprSyntax, name: String
    ) -> ClosureExprSyntax? {
        if let label = call.additionalTrailingClosures.first(where: { $0.label.text == "label" }) {
            return label.closure
        }
        let hasAction = call.arguments.contains { $0.label?.text == "action" }
        return name == "Link" || hasAction ? call.trailingClosure : nil
    }

    /// Whether a call sets a hierarchical foreground style, such as `.foregroundStyle(.secondary)`.
    ///
    /// - Parameter call: The call.
    /// - Returns: True when it does.
    private static func isFaintStyle(_ call: FunctionCallExprSyntax) -> Bool {
        guard
            call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
                == "foregroundStyle"
        else {
            return false
        }
        return call.arguments.contains { argument in
            hierarchicalStyles.contains(argument.expression.trimmedDescription)
        }
    }

    /// Whether code sets a hierarchical foreground style anywhere.
    ///
    /// - Parameter node: The code.
    /// - Returns: True when it does.
    private static func holdsFaintStyle(_ node: Syntax) -> Bool {
        calls(in: node).contains { isFaintStyle($0) }
    }

    /// The names a piece of code refers to.
    ///
    /// - Parameter node: The code.
    /// - Returns: Each name, as written.
    private static func names(in node: Syntax) -> [String] {
        let own = node.as(DeclReferenceExprSyntax.self).map { [$0.baseName.text] } ?? []
        return own + node.children(viewMode: .sourceAccurate).flatMap { names(in: $0) }
    }

    /// The properties and functions declared in a piece of code.
    ///
    /// - Parameter node: The code.
    /// - Returns: Each one's name and body.
    private static func declarations(in node: Syntax) -> [(name: String, body: Syntax)] {
        var found: [(name: String, body: Syntax)] = []
        if let function = node.as(FunctionDeclSyntax.self), let body = function.body {
            found.append((function.name.text, Syntax(body)))
        }
        if let variable = node.as(VariableDeclSyntax.self) {
            for binding in variable.bindings {
                if let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text,
                    let body = binding.accessorBlock
                {
                    found.append((name, Syntax(body)))
                }
            }
        }
        return found + node.children(viewMode: .sourceAccurate).flatMap { declarations(in: $0) }
    }

    /// The views a view builder's statements give, the branches of each `if` included.
    ///
    /// - Parameter statements: The statements.
    /// - Returns: Each expression that gives a view.
    private static func expressions(in statements: CodeBlockItemListSyntax) -> [ExprSyntax] {
        statements.flatMap { statement -> [ExprSyntax] in
            let expression: ExprSyntax
            switch statement.item {
            case .expr(let item):
                expression = item

            case .stmt(let item):
                // An `if` that begins a statement stands as a statement of its own.
                guard let wrapped = item.as(ExpressionStmtSyntax.self)?.expression else {
                    return []
                }
                expression = wrapped

            default:
                return []
            }
            guard let branch = expression.as(IfExprSyntax.self) else {
                return [expression]
            }
            return branches(of: branch)
        }
    }

    /// The views an `if` gives, in all its branches.
    ///
    /// - Parameter branch: The `if`.
    /// - Returns: Each expression that gives a view.
    private static func branches(of branch: IfExprSyntax) -> [ExprSyntax] {
        var found = expressions(in: branch.body.statements)
        switch branch.elseBody {
        case .ifExpr(let next):
            found += branches(of: next)

        case .codeBlock(let block):
            found += expressions(in: block.statements)

        case nil:
            break
        }
        return found
    }
}
