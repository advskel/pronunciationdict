import Testing

@testable import PronounceKit

/// Tests of the checks of a model's answer (`08` §1).
internal struct AnswerCheckTests {
    /// A record of one American pronunciation.
    ///
    /// - Parameters:
    ///   - spelling: Its spelling.
    ///   - ipa: Its pronunciation, in stored form.
    /// - Returns: The record.
    /// - Throws: `RecordError` when it is not valid.
    private static func record(_ spelling: String, _ ipa: String = "blɔɹf") throws -> Record {
        try Record(spelling: spelling, kind: .word, pronunciations: [RecordPronunciation(ipa: ipa)])
    }

    @Test
    internal func `REQ-ANS-1 an answer has one to three records`() throws {
        #expect(throws: AnswerError.recordCount(0)) {
            try AnswerCheck.check([], query: "blorf")
        }
        let four = try (0..<4).map { _ in try Self.record("Blorf") }
        #expect(throws: AnswerError.recordCount(4)) {
            try AnswerCheck.check(four, query: "blorf")
        }
        let three = try (0..<3).map { _ in try Self.record("Blorf") }
        #expect(try AnswerCheck.check(three, query: "blorf").count == 3)
        #expect(throws: AnswerError.recordCount(4)) {
            try AnswerCheck.check(lines: Array(repeating: "{}", count: 4), query: "blorf")
        }
    }

    @Test
    internal func `REQ-ANS-2 a record spelled with another key is discarded`() throws {
        let kept = try AnswerCheck.check(
            [Self.record("Blorf"), Self.record("Florb")], query: "blorf’")
        #expect(kept.map(\.spelling) == ["Blorf"])
        #expect(throws: AnswerError.noValidRecord) {
            try AnswerCheck.check([Self.record("Florb")], query: "blorf")
        }
        #expect(throws: AnswerError.noValidRecord) {
            try AnswerCheck.check([Self.record("Blorf")], query: "...")
        }
    }

    @Test
    internal func `REQ-ANS-2 an answer's IPA is read under section 3.1 and normalized`() throws {
        let line = #"{"spelling":"Blorf","kind":"word","prons":[{"ipa":"/ˈblɔːɹf/"}]}"#
        let records = try AnswerCheck.check(lines: [line], query: "blorf")
        #expect(records.first?.pronunciations.map(\.ipa) == ["blɔɹf"])
        let optional = #"{"spelling":"Blorf","kind":"word","prons":[{"ipa":"ˈblɔ(ɹ)fə"}]}"#
        let read = try AnswerCheck.check(lines: [optional], query: "blorf")
        #expect(read.first?.pronunciations.map(\.ipa) == ["ˈblɔɹfə"])
    }

    @Test
    internal func `REQ-ANS-2 readings that normalize to one pronunciation are kept once`()
        throws
    {
        // R4-12: two spellings of one pronunciation are no reason to discard the record.
        let line = #"{"spelling":"cat","kind":"word","prons":[{"ipa":"/kæt/"},{"ipa":"kæt"}]}"#
        let records = try AnswerCheck.check(lines: [line], query: "cat")
        #expect(records.first?.pronunciations.map(\.ipa) == ["kæt"])
        // Table 2.1 makes æɹ and ɛɹ one in General American form.
        let merged =
            #"{"spelling":"Wilkes-Barre","kind":"place","context":"Wilkes-Barre, Pennsylvania","#
            + #""prons":[{"ipa":"ˈwɪlksˌbæɹi"},{"ipa":"ˈwɪlksˌbɛɹi"}]}"#
        let place = try AnswerCheck.check(lines: [merged], query: "Wilkes-Barre")
        #expect(place.first?.pronunciations.map(\.ipa) == ["ˈwɪlksˌbɛɹi"])
    }

    @Test
    internal func `REQ-ANS-4 a local or self answer is read in General American form`() throws {
        // D-366 (j): the label is checked, but the IPA is read as General American writes it.
        let line = #"{"spelling":"Mary","kind":"name","prons":[{"ipa":"ˈmæɹi","label":"self"}]}"#
        let records = try AnswerCheck.check(lines: [line], query: "mary")
        #expect(records.first?.pronunciations.map(\.ipa) == ["ˈmɛɹi"])
    }

    @Test
    internal func `REQ-ANS-2 a record with an IPA that cannot be read is discarded`() throws {
        let bad = #"{"spelling":"Blorf","kind":"word","prons":[{"ipa":"blɔ#f"}]}"#
        let good = #"{"spelling":"Blorf","kind":"name","prons":[{"ipa":"blɔɹf"}]}"#
        #expect(try AnswerCheck.check(lines: [bad, good], query: "blorf").map(\.kind) == [.name])
        #expect(throws: AnswerError.noValidRecord) {
            try AnswerCheck.check(lines: [bad, "not json"], query: "blorf")
        }
    }

    @Test
    internal func `REQ-ANS-3 an original passes the checks of section 6`() throws {
        let good = #"""
            {"spelling":"Blorf","kind":"word","prons":[{"ipa":"blɔɹf"},\#
            {"ipa":"blɔʁf","lang":"de","label":"original"}]}
            """#
        #expect(try AnswerCheck.check(lines: [good], query: "blorf").count == 1)
        let bad = #"""
            {"spelling":"Blorf","kind":"word","prons":[{"ipa":"blɔɹf"},\#
            {"ipa":"/blɔʁf/","lang":"de","label":"original"}]}
            """#
        #expect(throws: AnswerError.noValidRecord) {
            try AnswerCheck.check(lines: [bad], query: "blorf")
        }
    }

    @Test
    internal func `REQ-ANS-4 an answer may not give a label the merge or the app assigns`() {
        let guess = #"{"spelling":"Blorf","kind":"word","prons":[{"ipa":"blɔɹf","label":"guess"}]}"#
        #expect(throws: AnswerError.noValidRecord) {
            try AnswerCheck.check(lines: [guess], query: "blorf")
        }
    }

    @Test
    internal func `REQ-ANS-5 a respelling is removed before the record is read`() throws {
        let line = #"""
            {"spelling":"Blorf","kind":"word","respelling":"BLORF",\#
            "prons":[{"ipa":"blɔɹf","respelling":"BLORF"}]}
            """#
        #expect(try AnswerCheck.check(lines: [line], query: "blorf").count == 1)
    }
}
