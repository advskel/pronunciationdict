internal import SwiftSyntax

/// What a declaration's doc comment has to name: its parameters, its return value, and whether it
/// throws (REQ-DEV-4).
internal struct DeclarationSignature {
    /// The return types that are not a value.
    private static let valuelessTypes: Set<String> = ["Void", "()", "Never"]

    /// The inner names of the parameters, in order, without the parameters named `_`.
    internal let parameters: [String]

    /// Whether the declaration returns a value.
    internal let returnsValue: Bool

    /// Whether the declaration can throw an error. `rethrows` does not count.
    internal let throwsError: Bool

    /// Reads the signature of a function, an initializer, a subscript, or a property.
    ///
    /// - Parameter node: The declaration.
    internal init?(_ node: Syntax) {
        if let function = node.as(FunctionDeclSyntax.self) {
            self.init(function.signature)
        } else if let initializer = node.as(InitializerDeclSyntax.self) {
            self.init(initializer.signature)
        } else if let item = node.as(SubscriptDeclSyntax.self) {
            self.init(
                parameters: Self.names(of: item.parameterClause.parameters),
                returnsValue: true,
                throwsError: Self.hasThrowingGetter(item.accessorBlock)
            )
        } else if let variable = node.as(VariableDeclSyntax.self) {
            self.init(
                parameters: [],
                returnsValue: false,
                throwsError: variable.bindings.contains { Self.hasThrowingGetter($0.accessorBlock) }
            )
        } else {
            return nil
        }
    }

    /// Reads the signature of a function or an initializer.
    ///
    /// - Parameter signature: The signature.
    private init(_ signature: FunctionSignatureSyntax) {
        let returnType = signature.returnClause?.type.trimmedDescription
        self.init(
            parameters: Self.names(of: signature.parameterClause.parameters),
            returnsValue: returnType.map { !Self.valuelessTypes.contains($0) } ?? false,
            throwsError: Self.canThrow(signature.effectSpecifiers?.throwsClause)
        )
    }

    /// Sets each property.
    ///
    /// - Parameters:
    ///   - parameters: The inner names of the parameters.
    ///   - returnsValue: Whether the declaration returns a value.
    ///   - throwsError: Whether the declaration can throw an error.
    private init(parameters: [String], returnsValue: Bool, throwsError: Bool) {
        self.parameters = parameters
        self.returnsValue = returnsValue
        self.throwsError = throwsError
    }

    /// Lists the names by which a body refers to its parameters.
    ///
    /// - Parameter parameters: The parameters of a function, an initializer, or a subscript.
    /// - Returns: The inner names, without backticks and without the unnamed ones.
    private static func names(of parameters: FunctionParameterListSyntax) -> [String] {
        parameters
            .map { ($0.secondName ?? $0.firstName).text.trimmingCharacters(in: ["`"]) }
            .filter { $0 != "_" }
    }

    /// Whether a `throws` clause lets an error out.
    ///
    /// - Parameter clause: The clause, if the declaration has one.
    /// - Returns: `true` for `throws` and for `throws` with an error type other than `Never`.
    private static func canThrow(_ clause: ThrowsClauseSyntax?) -> Bool {
        guard let clause, clause.throwsSpecifier.tokenKind == .keyword(.throws) else {
            return false
        }
        return clause.type?.trimmedDescription != "Never"
    }

    /// Whether a property's or a subscript's getter can throw.
    ///
    /// - Parameter block: The accessors, if the declaration has any.
    /// - Returns: `true` if an accessor is marked `throws`.
    private static func hasThrowingGetter(_ block: AccessorBlockSyntax?) -> Bool {
        guard case .accessors(let accessors) = block?.accessors else {
            return false
        }
        return accessors.contains { canThrow($0.effectSpecifiers?.throwsClause) }
    }
}
