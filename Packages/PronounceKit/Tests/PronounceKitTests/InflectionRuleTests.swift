import Testing

@testable import PronounceKit

/// Tests of one way an ending comes off a word, where English has it (REQ-WF-1, D-244, D-513).
internal struct InflectionRuleTests {
    /// The rule for a bare s, as `InflectionBase` has it.
    private static let bareS = InflectionRule(
        suffix: "s",
        replacement: "",
        ending: .plural,
        undoublesStem: false
    )
    .never(after: ["s", "x", "z", "ch", "sh"])

    /// The rule for a bare d, as `InflectionBase` has it.
    private static let bareD = InflectionRule(
        suffix: "d",
        replacement: "",
        ending: .past,
        undoublesStem: false
    )
    .only(after: ["e"])

    /// The stems a rule gives.
    ///
    /// - Parameters:
    ///   - rule: The rule.
    ///   - word: The word.
    /// - Returns: The stems, as text.
    private static func stems(_ rule: InflectionRule, _ word: String) -> [String] {
        rule.stems(of: Array(word)).map { String($0) }
    }

    @Test(
        arguments: [
            ("adamss", []), ("ADAMSS", []), ("foxs", []), ("Foxs", []), ("buzzs", []),
            ("churchs", []), ("CHURCHS", []), ("dishs", []), ("DiShS", []),
            ("cats", ["cat"]), ("CATS", ["CAT"]), ("tics", ["tic"]), ("sleuths", ["sleuth"]),
            ("bahs", ["bah"]), ("boxes", ["boxe"]), ("ladys", ["lady"]),
        ] as [(String, [String])])
    internal func `D-513 a rule that never follows some letters gives no stem after them`(
        word: String, stems: [String]
    ) {
        #expect(Self.stems(Self.bareS, word) == stems)
    }

    @Test(
        arguments: [
            ("freed", ["free"]), ("FREED", ["FREE"]), ("agreed", ["agree"]), ("richardd", []),
            ("RICHARDD", []), ("tomd", []), ("sandd", []), ("heard", []),
        ] as [(String, [String])])
    internal func `D-513 a rule that follows only some letters gives a stem only after them`(
        word: String, stems: [String]
    ) {
        #expect(Self.stems(Self.bareD, word) == stems)
    }

    @Test(
        arguments: [
            ("OK'd", ["OK'"]), ("OK\u{2019}d", ["OK\u{2019}"]), ("Tom'd", ["Tom'"]),
            ("TOM'D", ["TOM'"]), ("Tom\u{02BC}d", ["Tom\u{02BC}"]),
        ] as [(String, [String])])
    internal func `D-513 an apostrophe lets a rule that follows only e give a stem`(
        word: String, stems: [String]
    ) {
        #expect(Self.stems(Self.bareD, word) == stems)
    }

    @Test(
        arguments: [
            ("Marx's", ["Marx'"]), ("Marx\u{2019}s", ["Marx\u{2019}"]), ("cat's", ["cat'"]),
            ("buzz's", ["buzz'"]), ("church's", ["church'"]),
        ] as [(String, [String])])
    internal func `D-513 an apostrophe lets a rule that never follows s give a stem`(
        word: String, stems: [String]
    ) {
        #expect(Self.stems(Self.bareS, word) == stems)
    }

    @Test
    internal func `D-513 a word of no more letters than the suffix has no stem`() {
        #expect(Self.stems(Self.bareS, "s").isEmpty)
        #expect(Self.stems(Self.bareD, "d").isEmpty)
        #expect(Self.stems(Self.bareS, "").isEmpty)
        // One letter more is a stem of one letter, which only P-WF-1 turns down.
        #expect(Self.stems(Self.bareS, "as") == ["a"])
        #expect(Self.stems(Self.bareD, "ed") == ["e"])
        #expect(Self.stems(Self.bareS, "ss").isEmpty)
    }

    @Test
    internal func `D-513 the possessive rule takes the stem as it is, with its apostrophe`() {
        let rule = InflectionRule(possessiveOf: .plural)
        #expect(Self.stems(rule, "boys'") == ["boy"])
        #expect(Self.stems(rule, "Marx's") == ["Marx"])
        #expect(Self.stems(rule, "Harry\u{2019}s") == ["Harry"])
        #expect(Self.stems(rule, "PEABODY'S") == ["PEABODY"])
        #expect(Self.stems(rule, "boys").isEmpty)
        #expect(Self.stems(rule, "boy'z").isEmpty)
        #expect(Self.stems(rule, "'s").isEmpty)
    }
}
