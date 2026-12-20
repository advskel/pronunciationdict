import Testing

@testable import PronounceFlow

/// Tests of the Debug-only Speech check's words (REQ-UI-31, D-341).
internal struct SpeechCheckTests {
    @Test
    internal func `REQ-UI-31 the Speech check lists table 6.1 then table 8.2`() {
        let items = SpeechCheck.items
        #expect(items.count == 27)
        #expect(items.first?.spelling == "Peabody")
        #expect(items.first?.speechForms == "ˈpi.bə.di")
        #expect(items[19].spelling == "Beijing")
        #expect(items[24].speechForms == "ɪt ˈsɛ.tɹə")
    }

    @Test
    internal func `D-366 the Speech check ends with two words with a dot inside a syllable`() {
        let last = SpeechCheck.items.suffix(2)
        #expect(last.map(\.spelling) == ["Deutsch", "Weltschmerz"])
        #expect(last.map(\.speechForms) == ["dɔ͡ɪt.ʃ", "ˈvɛlt.ʃ.ˌmɛɹts"])
    }

    @Test
    internal func `D-336 the texts of speech are in the String Catalog`() throws {
        #expect(try DisplayTextsTests.shown(DisplayTexts.listen) == "Listen")
        #expect(try DisplayTextsTests.shown(DisplayTexts.speechCheck) == "Speech check")
    }
}
