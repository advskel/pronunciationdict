import Testing

@testable import PronounceKit

/// Tests of joining t and ʃ, and d and ʒ, by the spelling (D-190).
internal struct AffricatesTests {
    /// Joins a stored pronunciation's affricates for a spelling.
    ///
    /// - Parameters:
    ///   - text: The pronunciation, valid in the form.
    ///   - spelling: The spelling it is for.
    ///   - form: The form it was made in.
    /// - Returns: The joined pronunciation's text.
    /// - Throws: `IPAError` when it is not valid.
    private static func joined(
        _ text: String, spelling: String, form: IPAForm = .generalAmerican
    ) throws -> String {
        try AmericanIPA(text, form: form).joiningAffricates(spelling: spelling, form: form).text
    }

    @Test
    internal func `D-190 t then ʃ is tʃ unless the spelling has t before sh`() throws {
        #expect(try Self.joined("bɪt.ʃ", spelling: "bitch") == "bɪtʃ")
        #expect(try Self.joined("ˈʃæmfɚ", spelling: "chamfer") == "ˈʃæmfɚ")
        #expect(try Self.joined("ˈkɔɹt.ʃɪp", spelling: "courtship") == "ˈkɔɹt.ʃɪp")
        #expect(try Self.joined("ˈwɪlt.ʃɚ", spelling: "Wiltshire") == "ˈwɪlt.ʃɚ")
        #expect(try Self.joined("ˈnʌt.ʃɛl", spelling: "nut-shell") == "ˈnʌt.ʃɛl")
    }

    @Test
    internal func `D-190 d then ʒ is dʒ unless the spelling has d before zh, s, or g`() throws {
        #expect(try Self.joined("əˈbud.ʒə", spelling: "Abuja") == "əˈbudʒə")
        #expect(try Self.joined("ˈbʊzlʊd.ʒə", spelling: "Buzludzha") == "ˈbʊzlʊd.ʒə")
        #expect(try Self.joined("ˈwɪnd.ʒɚ", spelling: "Windsor") == "ˈwɪnd.ʒɚ")
        #expect(try Self.joined("ˈstɝbɹɪd.ʒ", spelling: "Stourbridge") == "ˈstɝbɹɪd.ʒ")
    }

    @Test
    internal func `D-190 the spelling is judged word by word`() throws {
        #expect(
            try Self.joined("ˈwaɪl ˈɡɑt.ʃəl ˈmænd.ʒiz", spelling: "Weil, Gotshal Manges")
                == "ˈwaɪl ˈɡɑt.ʃəl ˈmændʒiz")
        // t at the end of one word and sh at the start of the next is no t before sh.
        #expect(try Self.joined("ˈmaʊnt ˈʃæt.ʃə", spelling: "Mount Shasta") == "ˈmaʊnt ˈʃætʃə")
    }

    @Test
    internal func `D-190 a stress mark between them keeps them apart`() throws {
        #expect(try Self.joined("ˌɑntˈʃeɪ", spelling: "Antje") == "ˌɑntˈʃeɪ")
    }

    @Test
    internal func `D-190 the form is kept and nothing else changes`() throws {
        let local = IPAForm.keepingVowelsBeforeR
        #expect(try Self.joined("ˈmæɹit.ʃ", spelling: "marich", form: local) == "ˈmæɹitʃ")
        let unchanged = try AmericanIPA("ˈkɔɹt.ʃɪp")
        #expect(try unchanged.joiningAffricates(spelling: "courtship") == unchanged)
    }
}
