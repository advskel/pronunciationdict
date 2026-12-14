import Testing

@testable import PronounceKit

/// Tests of the comparison of REQ-MRG-2 (D-27, D-112).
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
}
