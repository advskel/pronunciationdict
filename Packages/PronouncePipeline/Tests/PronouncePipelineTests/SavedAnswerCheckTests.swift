import Testing

@testable import PronouncePipeline

/// Tests that the check of the saved answers finds what `check-review` would have refused
/// (REQ-REV-3, R7-16).
internal struct SavedAnswerCheckTests {
    /// An answer about *row* as it is saved.
    ///
    /// - Parameter change: What is changed in an answer that says nothing.
    /// - Returns: The answer.
    private static func answer(_ change: (inout SpellingAnswer) -> Void) -> SpellingAnswer {
        var answer = SpellingAnswer(key: "row", fingerprint: "0123456789ab")
        change(&answer)
        return answer
    }

    /// A fix of the first meaning.
    ///
    /// - Parameter change: What it changes.
    /// - Returns: The fix.
    private static func fix(_ change: (inout ReviewFix) -> Void) -> ReviewFix {
        var fix = ReviewFix(of: 1)
        change(&fix)
        return fix
    }

    @Test
    internal func `REQ-REV-3 a saved answer that keeps the rules is found right`() throws {
        let full = Self.answer { answer in
            answer.order = [3, 1]
            answer.sounds = ["2": "ɹoʊ"]
            answer.doubts = ["ɹaʊ"]
            answer.uses = ["2": "a line of things", "3": "to move a boat"]
            answer.fixes = [
                Self.fix { fix in
                    fix.kind = "fiction"
                    fix.series = "Dune"
                }
            ]
            answer.additions = [
                ReviewAddition(kind: "place", detail: "Town in Kent", series: nil, ipa: "ɹoʊ")
            ]
            answer.ipa = "ɹoʊ"
        }
        #expect(try SavedAnswerCheck.keepsRules(full))
        #expect(try SavedAnswerCheck.keepsRules(Self.answer { $0.ipa = "ɹoʊ" }))
        for fix in [
            Self.fix { $0.series = "Dune" }, Self.fix { $0.kind = "word" },
            Self.fix { $0.isGone = true }, Self.fix { $0.detail = "A line of things" },
        ] {
            #expect(try SavedAnswerCheck.keepsRules(Self.answer { $0.fixes = [fix] }))
        }
    }

    @Test
    internal func `REQ-REV-3 a saved answer that breaks a rule is found`() throws {
        let long = String(repeating: "far too long ", count: 6) + "for a card"
        let broken = [
            Self.answer { $0.uses = ["1": "a line (of things)"] },
            Self.answer { $0.uses = ["1": long] },
            Self.answer { $0.uses = ["1": "a line", "2": "a line"] },
            Self.answer { $0.order = [1, 2, 3, 4] },
            Self.answer { $0.order = [2, 2] },
            Self.answer { $0.order = [0] },
            Self.answer { $0.sounds = ["first": "ɹoʊ"] },
            Self.answer { $0.fixes = [Self.fix { $0.kind = "fiction" }] },
            Self.answer { $0.fixes = [Self.fix { $0.detail = "A line | of things" }] },
            Self.answer { $0.fixes = [Self.fix { $0.detail = long }] },
            Self.answer { $0.fixes = [Self.fix { $0.kind = "nothing" }] },
            // A fix that says nothing.
            Self.answer { $0.fixes = [ReviewFix(of: 1)] },
            Self.answer { answer in
                answer.fixes = [
                    Self.fix { fix in
                        fix.kind = "person"
                        fix.detail = "American singer"
                    }
                ]
            },
            Self.answer { answer in
                answer.additions = [
                    ReviewAddition(kind: "place", detail: nil, series: nil, ipa: "ɹoʊ")
                ]
            },
            Self.answer { answer in
                answer.additions = [
                    ReviewAddition(kind: "place", detail: "Town", series: nil, ipa: "not ipa")
                ]
            },
            SpellingAnswer(key: "Row", fingerprint: "0123456789ab"),
        ]
        for answer in broken {
            #expect(try !SavedAnswerCheck.keepsRules(answer), "\(answer)")
        }
    }
}
