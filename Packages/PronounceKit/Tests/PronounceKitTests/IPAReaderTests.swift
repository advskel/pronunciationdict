import Testing

@testable import PronounceKit

/// Tests of reading an American English IPA string into words (`03` §2).
internal struct IPAReaderTests {
    @Test
    internal func `D-152 a lone dot is dropped`() throws {
        #expect(try AmericanIPA("ˈpibədi .").text == "ˈpibədi")
        #expect(try AmericanIPA(". ˈpibədi .. di").text == "ˈpibədi di")
        #expect(throws: IPAError.empty) { try AmericanIPA(".") }
        #expect(throws: IPAError.empty) { try AmericanIPA(". ..") }
        #expect(try AmericanIPA(tokens: [[], [.phoneme("p"), .phoneme("i")], []]).text == "pi")
        #expect(throws: IPAError.empty) { try AmericanIPA(tokens: [[]]) }
    }

    @Test
    internal func `D-152 ɜ is read and written as ɝ, never stored`() throws {
        #expect(try AmericanIPA("nɜs").text == "nɝs")
        #expect(!AmericanIPA.isValid("nɜs"))
        #expect(try IPAReader.words(of: "nɜs") == [[.phoneme("n"), .phoneme("ɜ"), .phoneme("s")]])
    }
}
