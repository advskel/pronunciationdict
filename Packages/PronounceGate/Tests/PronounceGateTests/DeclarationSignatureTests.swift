import Testing

/// Tests of what a doc comment has to say about a declaration's parameters, return value, and
/// thrown errors (REQ-DEV-4).
internal struct DeclarationSignatureTests {
    @Test
    internal func `REQ-DEV-4 a summary alone is not enough for a function with parameters`() {
        let source = """
            /// A summary.
            func f(first: Int, second: Int) {}
            """
        let expected = [
            "2: the doc comment has no entry for the parameter 'first'",
            "2: the doc comment has no entry for the parameter 'second'",
        ]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `REQ-DEV-4 either form of parameter entry counts`() {
        let source = """
            /// A summary.
            ///
            /// - Parameters:
            ///   - first: One.
            ///   - parameters: Two, whose name is also the section's.
            func f(first: Int, parameters: Int) {}
            /// A summary.
            ///
            /// - Parameter first: One.
            /// - Parameter second: Two.
            func g(first: Int, second: Int) {}
            """
        #expect(CheckerHarness.messages(source).isEmpty)
    }

    @Test
    internal func `REQ-DEV-4 the name to document is the one the body uses`() {
        let source = """
            /// A summary.
            ///
            /// - Parameters:
            ///   - inner: One.
            ///   - `class`: Two.
            func f(outer inner: Int, _: Int, `class`: Int) {}
            /// A summary.
            ///
            /// - Parameter outer: One.
            func g(outer inner: Int) {}
            """
        let expected = [
            "10: the doc comment has no entry for the parameter 'inner'",
            "10: the doc comment names a parameter 'outer' that does not exist",
        ]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `REQ-DEV-4 an entry for a parameter that does not exist is found`() {
        let source = """
            /// A summary.
            ///
            /// - Parameter gone: It was removed.
            func f() {}
            """
        #expect(
            CheckerHarness.messages(source) == [
                "4: the doc comment names a parameter 'gone' that does not exist"
            ])
    }

    @Test
    internal func `REQ-DEV-4 a return value needs a Returns entry`() {
        let source = """
            /// A summary.
            func f() -> Int { 1 }
            /// A summary.
            ///
            /// - Returns: One.
            func g() -> Int { 1 }
            /// A summary.
            func h() -> Void {}
            /// A summary.
            func i() -> () {}
            /// A summary.
            func j() -> Never { fatalError("never") }
            """
        #expect(CheckerHarness.messages(source) == ["2: the doc comment has no 'Returns:' entry"])
    }

    @Test
    internal func `REQ-DEV-4 a thrown error needs a Throws entry`() {
        let source = """
            /// A summary.
            func f() throws {}
            /// A summary.
            func g() throws(E) {}
            /// A summary.
            ///
            /// - Throws: `E` when it fails.
            func h() async throws {}
            /// A summary.
            ///
            /// - Parameter body: The work.
            func i(body: () throws -> Void) rethrows {}
            /// A summary.
            func j() throws(Never) {}
            """
        let expected = [
            "2: the doc comment has no 'Throws:' entry",
            "4: the doc comment has no 'Throws:' entry",
        ]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `REQ-DEV-4 an entry without text does not count`() {
        let source = """
            /// A summary.
            ///
            /// - Parameter x:
            /// - Parameter:
            /// - Returns:
            /// - Throws:
            func f(x: Int) throws -> Int { x }
            """
        let expected = [
            "7: the doc comment has no entry for the parameter 'x'",
            "7: the doc comment has no 'Returns:' entry",
            "7: the doc comment has no 'Throws:' entry",
        ]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `REQ-DEV-4 initializers and subscripts are checked like functions`() {
        let source = """
            /// A type.
            struct S {
                /// An initializer.
                init(x: Int) throws {}
                /// A subscript.
                subscript(index: Int) -> Int { index }
                /// An initializer.
                ///
                /// - Parameter x: A value.
                /// - Throws: Never, in fact.
                init(y x: Int) throws {}
            }
            """
        let expected = [
            "4: the doc comment has no entry for the parameter 'x'",
            "4: the doc comment has no 'Throws:' entry",
            "6: the doc comment has no entry for the parameter 'index'",
            "6: the doc comment has no 'Returns:' entry",
        ]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `REQ-DEV-4 a getter that throws needs a Throws entry`() {
        let source = """
            /// A type.
            struct S {
                /// A property.
                var p: Int { get throws { 1 } }
                /// A property.
                ///
                /// - Throws: Never, in fact.
                var q: Int { get throws { 1 } }
                /// A subscript.
                ///
                /// - Returns: One.
                subscript() -> Int { get throws { 1 } }
                /// A property.
                var r: Int { get { 1 } }
            }
            """
        let expected = [
            "4: the doc comment has no 'Throws:' entry",
            "12: the doc comment has no 'Throws:' entry",
        ]
        #expect(CheckerHarness.messages(source) == expected)
    }

    @Test
    internal func `REQ-DEV-4 only a comment right before the declaration counts`() {
        let source = """
            /// A comment that a blank line cuts off.

            func f() {}
            ///
            func g() {}
            // An ordinary comment.
            func h() {}
            /** A block comment. */
            func i() {}
            /// A comment before an attribute.
            @discardableResult
            public func j() {}
            """
        let expected = [
            "3: the function has no doc comment",
            "5: the function has no doc comment",
            "7: the function has no doc comment",
        ]
        #expect(CheckerHarness.messages(source) == expected)
    }
}
