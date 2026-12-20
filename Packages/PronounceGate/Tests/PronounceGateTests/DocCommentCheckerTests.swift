import Testing

@testable import PronounceGate

/// Tests of which declarations need a doc comment (REQ-DEV-4, D-55), and which tests are exempt
/// (D-52).
internal struct DocCommentCheckerTests {
    @Test(arguments: [
        ("actor A {}", "actor"),
        ("class C {}", "class"),
        ("enum E {}", "enum"),
        ("extension Int {}", "extension"),
        ("func f() {}", "function"),
        ("infix operator +++", "operator"),
        ("let x = 1", "property"),
        ("macro m() = #externalMacro(module: \"M\", type: \"T\")", "macro"),
        ("precedencegroup G {}", "precedence group"),
        ("protocol P {}", "protocol"),
        ("struct S {}", "struct"),
        ("typealias T = Int", "type alias"),
        ("var x: Int { 1 }", "property"),
    ])
    internal func `REQ-DEV-4 a declaration of any kind needs a doc comment`(
        source: String,
        kind: String
    ) {
        #expect(CheckerHarness.messages(source) == ["1: the \(kind) has no doc comment"])
        #expect(CheckerHarness.messages("/// A summary.\n\(source)").isEmpty)
    }

    @Test(arguments: [
        ("class C { deinit {} }", "deinitializer"),
        ("class C { override func f() {} }", "function"),
        ("enum E { case one, two }", "enum case"),
        ("protocol P { associatedtype T }", "associated type"),
        ("protocol P { func f() }", "function"),
        ("protocol P { var x: Int { get } }", "property"),
        ("struct S { init() {} }", "initializer"),
        ("struct S { private let x = 1 }", "property"),
        ("struct S { private struct T {} }", "struct"),
        ("struct S { static let x = 1 }", "property"),
        ("struct S { subscript() -> Int { 1 } }", "subscript"),
        ("struct S { var body: Int { 1 } }", "property"),
    ])
    internal func `D-55 every member needs a doc comment, private ones and overrides included`(
        source: String,
        kind: String
    ) {
        #expect(
            CheckerHarness.messages("/// A summary.\n\(source)") == [
                "2: the \(kind) has no doc comment"
            ])
    }

    @Test
    internal func `D-55 a declaration inside an extension or a conditional block is checked`() {
        let source = """
            /// A summary.
            extension Int {
                func f() {}
            }
            #if DEBUG
                func g() {}
            #endif
            """
        let expected = ["3: the function has no doc comment", "6: the function has no doc comment"]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `D-55 nothing inside a function body needs a doc comment`() {
        let source = """
            /// A function.
            func f() {
                let local = 1
                func inner(x: Int) -> Int { x }
                struct Local { var y = 2 }
            }
            /// A type.
            struct S {
                /// An initializer.
                init() { let a = 1 }
                /// A property with a getter.
                var p: Int { let b = 1; return b }
                /// A property made by a closure.
                let q: Int = { let c = 1; return c }()
                /// A subscript.
                ///
                /// - Returns: One.
                subscript() -> Int { let d = 1; return d }
            }
            /// A class.
            class C {
                /// A deinitializer.
                deinit { let e = 1 }
            }
            """
        #expect(CheckerHarness.messages(source).isEmpty)
    }

    @Test(arguments: ["REQ-KEY-1 the key", "REQ-A11Y-12 x", "D-48 x", "A-19 x", "P-DEV-1 x", "D-7"])
    internal func `D-52 a test named for a requirement ID is exempt`(name: String) {
        let source = """
            /// A suite.
            struct Tests {
                @Test
                func `\(name)`(value: Int) throws {}
            }
            """
        #expect(CheckerHarness.messages(source).isEmpty)
    }

    @Test(arguments: [
        "plainName", "`the key REQ-KEY-1`", "`REQ-KEY-1x`", "`req-key-1 x`", "`REQ-KEY x`",
    ])
    internal func `D-52 a test with any other name is not exempt`(name: String) {
        let source = """
            /// A suite.
            struct Tests {
                @Test
                func \(name)() {}
            }
            """
        #expect(CheckerHarness.messages(source) == ["3: the function has no doc comment"])
    }

    @Test
    internal func `D-52 a helper and a suite are not exempt`() {
        let source = """
            struct Tests {
                func `REQ-KEY-1 a helper with the name of a test`() {}
            }
            """
        let expected = ["1: the struct has no doc comment", "2: the function has no doc comment"]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `REQ-DEV-4 a finding names the path, the line, and the column`() {
        let findings = DocCommentChecker.findings(in: "\n  func f() {}", path: "Folder/File.swift")
        let expected = "Folder/File.swift:2:3: error: the function has no doc comment (REQ-DEV-4)"
        #expect(findings.map(\.text) == [expected])
    }

    @Test
    internal func `REQ-DEV-4 a doc comment needs a summary before its first entry (R4-18)`() {
        let source = """
            /// - Returns: One.
            func f() -> Int { 1 }
            /**
                - Returns: Two.
            */
            func g() -> Int { 2 }
            /// One.
            ///
            /// - Returns: One.
            func h() -> Int { 1 }
            """
        #expect(
            CheckerHarness.messages(source) == [
                "2: the doc comment has no summary before its first entry",
                "6: the doc comment has no summary before its first entry",
            ])
    }

    @Test
    internal func `REQ-DEV-4 the marks of an empty block comment are not text (R4-18)`() {
        let source = """
            /** */
            func f() {}
            /**
                * A summary.
            */
            func g() {}
            """
        #expect(CheckerHarness.messages(source) == ["2: the function has no doc comment"])
    }

    @Test
    internal func `REQ-DEV-4 a callout after the parameters ends their list (R4-19)`() {
        let source = """
            /// A summary.
            ///
            /// - Parameters:
            ///   - a: One.
            ///   - b: Two.
            /// - Note: Not a parameter.
            /// - Important: Nor this.
            func f(a: Int, b: Int) {}
            """
        #expect(CheckerHarness.messages(source).isEmpty)
        let missing = source.replacingOccurrences(of: "///   - b: Two.\n", with: "")
        #expect(
            CheckerHarness.messages(missing) == [
                "7: the doc comment has no entry for the parameter 'b'"
            ])
    }
}
