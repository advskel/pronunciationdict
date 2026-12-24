import Testing

@testable import PronounceKit

/// Tests of the comparison of REQ-MRG-2 (D-27, D-112, D-215).
internal struct SameSoundKeyTests {
    /// Whether two stored pronunciations count as the same.
    ///
    /// - Parameters:
    ///   - first: One pronunciation, valid in General American.
    ///   - second: Another.
    /// - Returns: True when they count as the same.
    /// - Throws: `IPAError` when one is not valid.
    private static func same(_ first: String, _ second: String) throws -> Bool {
        try AmericanIPA(first).isSameSound(as: AmericanIPA(second))
    }

    @Test
    internal func `REQ-MRG-2 secondary stress and unstressed ɪ against ə do not count`() throws {
        #expect(try Self.same("ˈæfɪksɪz", "ˈæfəksəz"))
        #expect(try Self.same("ˈdɪkʃəˌnɛɹi", "ˈdɪkʃənɛɹi"))
        #expect(try Self.same("kənˈkludəd", "kənˈkludɪd"))
        #expect(try Self.same("dɪ ˈmɔɪn", "də ˈmɔɪn"))
    }

    @Test
    internal func `REQ-MRG-2 other differences count`() throws {
        #expect(try !Self.same("lɛd", "lid"))
        #expect(try !Self.same("ˈpɑlɪʃ", "ˈpoʊlɪʃ"))
        #expect(try !Self.same("ˈæbstɹækt", "æbˈstɹækt"))
        #expect(try !Self.same("ˈbɪtɚ", "ˈbətɚ"))
        #expect(try !Self.same("ˈpeɪvɚ", "ˈpəvɚ"))
        #expect(try !Self.same("ˈmɛɹi", "ˈmɛɹi ˈmɛɹi"))
    }

    @Test
    internal func `D-112 secondary marks go first, so a syllable they mark is unstressed`() throws {
        #expect(try Self.same("ɪnˈvaɪt", "ˌɪnˈvaɪt"))
        #expect(try Self.same("ˈæfɪksɪz", "ˈæˌfɪksɪz"))
        #expect(try Self.same("ˈsilɪft", "ˈsiˌlɪft"))
        #expect(try Self.same("ˈkɔɹt.ʃɪp", "ˈkɔɹtˌʃɪp"))
    }

    @Test
    internal func `D-112 the syllable of a one-syllable pronunciation is unstressed`() throws {
        #expect(try Self.same("tə", "tɪ"))
        #expect(try Self.same("wɪl", "wəl"))
        let marked = try AmericanIPA(tokens: [
            [.stress(.primary), .phoneme("t"), .phoneme("ɪ")]
        ])
        #expect(try marked.isSameSound(as: AmericanIPA("tə")))
        #expect(try SameSoundKey(AmericanIPA("tɪ")) == SameSoundKey(AmericanIPA("tə")))
    }

    @Test
    internal func `D-215 forms that differ only in word spaces are the same`() throws {
        #expect(try Self.same("ˈtæɡ ˌtim", "ˈtæɡˌtim"))
        #expect(try SameSoundKey(AmericanIPA("ˈtæɡ ˌtim")) == SameSoundKey(AmericanIPA("ˈtæɡˌtim")))
        #expect(try Self.same("ˈæfɪks ɪz", "ˈæfəksəz"))
    }

    @Test
    internal func `D-215 an extra primary stress where the other has a secondary or none`() throws {
        #expect(try Self.same("ˈtɛləˌpɔɹt", "ˈtɛləˈpɔɹt"))
        #expect(try Self.same("ˈsiˈaɪˈeɪ", "ˌsiˌaɪˈeɪ"))
        #expect(try Self.same("ˌsiˌaɪˈeɪ", "ˈsiˈaɪˈeɪ"))
        // A stress moved from one syllable to another still counts.
        #expect(try !Self.same("ˈɛkˌstɹækt", "ɛkˈstɹækt"))
        #expect(try !Self.same("ˈtɛləpɔɹt", "tɛləˈpɔɹt"))
        // An ɪ that loses its primary stress reads as ə, so the vowel differs.
        #expect(try !Self.same("ˈɪnˈsʌlt", "ɪnˈsʌlt"))
    }

    @Test
    internal func `D-215 the keys of a set join the forms the test links, in any order`() throws {
        let first = try AmericanIPA("ˈtɛləpɔɹt")
        let both = try AmericanIPA("ˈtɛləˈpɔɹt")
        let last = try AmericanIPA("tɛləˈpɔɹt")
        let other = try AmericanIPA("ˈtɛləpɔɹts")
        for forms in [[first, both, last, other], [other, last, both, first]] {
            let keys = SameSoundKey.keys(of: forms)
            #expect(keys[first] == keys[both] && keys[both] == keys[last])
            #expect(keys[other] != keys[first])
            // The shared key is that of the first form in code-point order.
            #expect(keys[first] == SameSoundKey(last))
        }
        // Without the form that links them, the two stay apart.
        let apart = SameSoundKey.keys(of: [first, last])
        #expect(apart[first] != apart[last])
        #expect(apart[first] == SameSoundKey(first))
    }

    @Test
    internal func `REQ-UI-9 a card reads ɝ as ɚ, which the merge keeps apart`() throws {
        let forms = try ["bɝˈlɪn", "bɚˈlɪn", "ˈbɝlɪn"].map { try AmericanIPA($0) }
        let merge = SameSoundKey.keys(of: forms)
        #expect(merge[forms[0]] != merge[forms[1]])
        let cards = SameSoundKey.cardKeys(of: forms)
        #expect(cards[forms[0]] == cards[forms[1]])
        #expect(cards[forms[0]] != cards[forms[2]])
        // Everything else is compared as the merge compares it.
        let others = try ["ˈlimə", "ˈlaɪmə"].map { try AmericanIPA($0) }
        #expect(Set(SameSoundKey.cardKeys(of: others).values).count == others.count)
    }

    @Test
    internal func `D-464 a card also reads as one the sounds that are respelled alike`() throws {
        for (first, second, isOne) in [
            // THUH and THUH, muh-RAN and muh-RAN, and ɝ read as ɚ.
            ("ðə", "ðʌ", true), ("məˈɹæn", "mʌˈɹæn", true), ("bɝˈlɪn", "bɚˈlɪn", true),
            // The stress, the letters, and the line under a voiced th tell sounds apart.
            ("ˈmʌɹən", "mʌˈɹæn", false), ("məˈɹæn", "məˈɹɑn", false), ("ðaɪ", "θaɪ", false),
        ] {
            let forms = [try AmericanIPA(first), try AmericanIPA(second)]
            let keys = SameSoundKey.readingKeys(of: forms)
            #expect((keys[forms[0]] == keys[forms[1]]) == isOne, "\(first) \(second)")
        }
        // The review tells the first two pairs apart, as its accepted answers do.
        let the = try ["ðə", "ðʌ"].map { try AmericanIPA($0) }
        let review = SameSoundKey.cardKeys(of: the)
        #expect(review[the[0]] != review[the[1]])
        // One form links two others: it reads as the first, and the merge has it as the last.
        let chain = try ["dʌˈnidɪn", "dəˈnidɪn", "dəˈnidən"].map { try AmericanIPA($0) }
        #expect(Set(SameSoundKey.readingKeys(of: chain).values).count == 1)
        let ends = [chain[0], chain[2]]
        #expect(Set(SameSoundKey.readingKeys(of: ends).values).count == ends.count)
    }
}
