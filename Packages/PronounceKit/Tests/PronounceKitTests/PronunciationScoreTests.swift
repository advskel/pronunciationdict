import Testing

@testable import PronounceKit

/// Tests of the evaluation's scores (REQ-EVAL-3, P-EVAL-3, D-290, D-292).
internal struct PronunciationScoreTests {
    /// Scores an answer against accepted pronunciations.
    ///
    /// - Parameters:
    ///   - answer: The answer, valid in General American.
    ///   - accepted: The accepted pronunciations, valid in General American.
    /// - Returns: The score.
    /// - Throws: `IPAError` when one is not valid.
    private static func score(_ answer: String, _ accepted: String...) throws
        -> PronunciationScore
    {
        PronunciationScore(
            answer: try AmericanIPA(answer), accepted: try accepted.map { try AmericanIPA($0) })
    }

    @Test
    internal func `REQ-EVAL-3 the same sound per REQ-MRG-2 is exact, close, and well stressed`()
        throws
    {
        let score = try Self.score("ˈæfəksəz", "ˈæfɪksɪz")
        #expect(score.isExact && score.isClose && score.hasRightStress)
        #expect(try Self.score("ɪnˈvaɪt", "ˌɪnˈvaɪt").isExact)
    }

    @Test
    internal func `P-EVAL-3 one phoneme substituted, inserted, or deleted is close`() throws {
        let substituted = try Self.score("ˈpibɑdi", "ˈpibədi")
        #expect(!substituted.isExact && substituted.isClose && substituted.hasRightStress)
        #expect(try Self.score("ˈpibədiz", "ˈpibədi").isClose)
        #expect(try Self.score("ˈpibdi", "ˈpibədi").isClose)
    }

    @Test
    internal func `P-EVAL-3 two phonemes changed is not close`() throws {
        let score = try Self.score("ˈpɛbɑdi", "ˈpibədi")
        #expect(!score.isClose && score.hasRightStress)
        #expect(try !Self.score("ˈpibədizz", "ˈpibədi").isClose)
    }

    @Test
    internal func `D-290 a stress moved with the same sounds is neither exact nor close`() throws {
        let score = try Self.score("ˈmɑntəɹeɪ", "ˌmɑntəˈɹeɪ")
        #expect(!score.isExact && !score.isClose && !score.hasRightStress)
    }

    @Test
    internal func `D-290 a sound dropped before the stress keeps it on the right syllable`() throws
    {
        let score = try Self.score("ˌmæsˈtʃusəts", "ˌmæsəˈtʃusəts")
        #expect(score.isClose && score.hasRightStress && !score.isExact)
        #expect(try Self.score("ˈlæskə", "əˈlæskə").hasRightStress)
    }

    @Test
    internal func `D-290 the stress is judged by lining up sounds, not by counting syllables`()
        throws
    {
        let far = try Self.score("ˈwɔɹsɛstɚ", "ˈwʊstɚ")
        #expect(far.hasRightStress && !far.isClose)
        #expect(try !Self.score("wəˈstɝ", "ˈwʊstɚ").hasRightStress)
    }

    @Test
    internal func `D-290 the lone syllable of a one-syllable word counts as stressed`() throws {
        #expect(try Self.score("lid", "lid").hasRightStress)
        #expect(try Self.score("ˈbɑɹi", "bɑɹ").hasRightStress)
        #expect(try !Self.score("bɑɹ", "bəˈɹeɪ").hasRightStress)
        #expect(try Self.score("lɛd", "lid").isClose)
    }

    @Test
    internal func `D-290 extra primaries keep the stress right, as REQ-MRG-2 has it`() throws {
        #expect(try Self.score("ˈnɔɹθ ˈædəmz", "ˌnɔɹθ ˈædəmz").isExact)
        #expect(try Self.score("ˈnɔɹθ ˈædəms", "ˌnɔɹθ ˈædəmz").isClose)
    }

    @Test
    internal func `REQ-EVAL-3 an answer scores against any accepted pronunciation`() throws {
        let score = try Self.score("lɛd", "lid", "lɛd")
        #expect(score.isExact)
        #expect(try Self.score("ˈɹɛkɚdz", "ˈɹɛkɚd", "ɹɪˈkɔɹd").isClose)
        #expect(try !Self.score("ɹɪˈkɔɹdz", "ˈɹɛkɚd").isClose)
    }

    @Test
    internal func `D-292 a kept vowel before r is compared in General American form`() throws {
        let own = try AmericanIPA("ˈhæɹi", form: .keepingVowelsBeforeR)
        let score = PronunciationScore(answer: try AmericanIPA("ˈhɛɹi"), accepted: [own])
        #expect(score.isExact)
        let reverse = PronunciationScore(answer: own, accepted: [try AmericanIPA("ˈhɛɹi")])
        #expect(reverse.isExact)
    }

    @Test
    internal func `D-290 the scores nest`() throws {
        let pairs = [
            ("ˈpibɑdi", "ˈpibədi"), ("ˈmɑntəɹeɪ", "ˌmɑntəˈɹeɪ"), ("ˈwɔɹsɛstɚ", "ˈwʊstɚ"),
            ("ˌmæsˈtʃusəts", "ˌmæsəˈtʃusəts"), ("lɛd", "lid"), ("ˈæfəksəz", "ˈæfɪksɪz"),
        ]
        for (answer, accepted) in pairs {
            let score = try Self.score(answer, accepted)
            #expect(!score.isExact || score.isClose)
            #expect(!score.isClose || score.hasRightStress)
        }
    }

    @Test
    internal func `REQ-REV-14 the distance is the nearest accepted sound's class`() throws {
        #expect(try Self.score("ˈæfəksəz", "ˈæfɪksɪz").distance == .same)
        #expect(try Self.score("ˈpibɑdi", "ˈpibədi").distance == .oneOff)
        #expect(try Self.score("ˈpɛbɑdi", "ˈpibədi").distance == .twoOff)
        #expect(try Self.score("ˈmɑntəɹeɪ", "ˌmɑntəˈɹeɪ").distance == .twoOff)
        #expect(try Self.score("ˈkætəlɔɡ", "ˈpibədi").distance == .far)
        #expect(try Self.score("ˈpibɑdi", "ˈkætəlɔɡ", "ˈpibədi").distance == .oneOff)
        #expect(SoundDistance.nearestFirst == SoundDistance.nearestFirst.sorted())
    }
}
