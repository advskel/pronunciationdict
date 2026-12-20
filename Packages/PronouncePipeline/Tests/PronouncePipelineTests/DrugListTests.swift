import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of the drug words that `gaps` reads, on rows cut from Drugs@FDA (D-386).
internal struct DrugListTests {
    @Test
    internal func `D-386 drug words: ingredients small, brands capitalized, most products first`()
        throws
    {
        let list = try DrugList.read(Fixture.data("drugsatfda.zip"), file: "d")
        #expect(
            list.words == [
                "adalimumab", "fluocinonide", "acetaminophen", "bitartrate", "citrate", "Humira",
                "hydrocodone", "Lidex", "tofacitinib", "Xeljanz", "Yuflyma",
            ])
    }

    @Test
    internal func `D-386 short runs and a biosimilar's suffix are not words`() {
        #expect(DrugList.words(in: "ADALIMUMAB-AATY") == ["adalimumab"])
        #expect(DrugList.words(in: "XELJANZ XR") == ["xeljanz"])
        #expect(
            DrugList.words(in: "ACETAMINOPHEN; HYDROCODONE BITARTRATE") == [
                "acetaminophen", "hydrocodone", "bitartrate",
            ])
        #expect(DrugList.words(in: "VITAMIN B-12 AND D3") == ["vitamin"])
        #expect(DrugList.words(in: "DEXTROAMP-SACCHARATE") == ["dextroamp", "saccharate"])
    }

    @Test
    internal func `D-386 an archive without the products file or its columns is refused`() {
        #expect(throws: PipelineError.self) { try DrugList.read(Data(), file: "d") }
        #expect(throws: PipelineError.self) {
            try DrugList.read(Fixture.data("stored.xlsx"), file: "d")
        }
    }
}
