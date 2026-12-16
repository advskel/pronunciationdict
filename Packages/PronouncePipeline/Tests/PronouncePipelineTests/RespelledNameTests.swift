import Testing

@testable import PronouncePipeline

/// Tests of reading the names of the two respelling sources (D-176) and VOA's capitals (D-171).
internal struct RespelledNameTests {
    /// The context of a name, or nil when it is not read.
    ///
    /// - Parameter written: The name as written.
    /// - Returns: The context.
    private static func context(_ written: String) -> String? {
        RespelledName(written)?.context
    }

    @Test
    internal func `D-176 Surname, Given gives Given Surname`() {
        #expect(Self.context("Picoult, Jodi") == "Jodi Picoult")
        #expect(RespelledName("De Niro, Robert")?.surname == "De Niro")
        #expect(RespelledName("Bono")?.surname == nil)
        #expect(Self.context("Bo Xilai") == "Bo Xilai")
    }

    @Test
    internal func `D-176 brackets, quotes, and alternatives are dropped`() {
        #expect(Self.context("Bohm, Karl [aka Boehm]") == "Karl Bohm")
        #expect(Self.context("D'Amato, Alfonse \"Al\"") == "Alfonse D'Amato")
        #expect(
            Self.context("Barbara, Joseph [\u{201C}Joe the Barber\u{201D}]") == "Joseph Barbara")
        #expect(Self.context("Bezos, Jeff/Jeffrey") == "Jeff Bezos")
        #expect(Self.context("Bergoglio, Jorge Mario / Pope Francis") == "Jorge Mario Bergoglio")
    }

    @Test
    internal func `D-176 a suffix after a second comma follows the name`() {
        #expect(Self.context("Blount, Roy, Jr.") == "Roy Blount Jr.")
        #expect(Self.context("Tedrow, Irene,") == "Irene Tedrow")
        #expect(Self.context("Nebel,") == "Nebel")
    }

    @Test
    internal func `D-176 anything else is not read`() {
        #expect(Self.context("Bove, III, Emil Joseph") == nil)
        #expect(Self.context("Alland, William (Bill)") == nil)
        #expect(Self.context("Givenchy, H.L. [see") == nil)
        #expect(Self.context(", Jodi") == nil)
    }

    @Test
    internal func `D-176 a dash standing alone and a year are not part of a name (R2-20)`() {
        #expect(Self.context("Haaland, Deb –") == "Deb Haaland")
        #expect(Self.context("Youssifou, Laila –") == "Laila Youssifou")
        #expect(Self.context("Netanyahu, Benjamin 2019") == "Benjamin Netanyahu")
        #expect(Self.context("Abdul -Ati") == "Abdul Ati")
        #expect(Self.context("Al-Sadr, Moqtada") == "Moqtada Al-Sadr")
    }

    @Test
    internal func `D-196 a respelling with more pieces than the name has words`() {
        let one = RespelledName("Zaporizhzhia")
        #expect(one?.lined("ZAH por EE zhah") == "ZAH-por-EE-zhah")
        #expect(one?.lined("ZAH-por-EE-zhah") == "ZAH-por-EE-zhah")
        let two = RespelledName("Shmyhal, Denys")
        #expect(two?.lined("DEN-iss SHMY-hall") == "DEN-iss SHMY-hall")
        #expect(two?.lined("DEN iss / SHMY hall") == nil)
        // A dash standing alone is no piece.
        let gaulle = RespelledName("DE GAULLE, CHARLES")
        #expect(gaulle?.lined("SHAHRL duh - GOHL") == "SHAHRL duh - GOHL")
        // The parts of a hyphenated word count as words.
        let hyphenated = RespelledName("Al-Masri, Abu Ayyub")
        #expect(hyphenated?.lined("AH-boo ah-YOOB ahl MAHS-ree") == "AH-boo ah-YOOB ahl MAHS-ree")
    }

    @Test
    internal func `D-172 the words of a name are counted between spaces`() {
        #expect(RespelledName("XI JINPING")?.wordCount == 2)
        #expect(RespelledName("Abbas, Ferhat")?.wordCount == 2)
    }

    @Test
    internal func `D-171 words in capitals take their capitals`() {
        #expect(VOACapitals.capitalized("ABBAS, FERHAT") == "Abbas, Ferhat")
        #expect(VOACapitals.capitalized("AATRE, V.K.") == "Aatre, V.K.")
        #expect(VOACapitals.capitalized("AL-SADR, MCDONALD O'BRIEN") == "Al-Sadr, McDonald O'Brien")
        #expect(VOACapitals.capitalized("DUTERTE, Rodrigo") == "Duterte, Rodrigo")
        #expect(VOACapitals.capitalized("Denys Shmyhal") == "Denys Shmyhal")
    }
}
