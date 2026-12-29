import Foundation
import Testing

@testable import PronouncePipeline

/// Tests of JMnedict's names in Latin letters (D-496, R8-29).
internal struct JapaneseNamesTests {
    @Test
    internal func `D-496 a u that begins a later character of a name stays in its letters`()
        throws
    {
        let entry = { (keb: String, reb: String) in
            "<entry>\n<k_ele>\n<keb>\(keb)</keb>\n</k_ele>\n<reb>\(reb)</reb>\n"
                + "<name_type>&surname;</name_type>\n</entry>\n"
        }
        let text =
            entry("園内", "そのうち") + entry("豊浦", "とようら") + entry("池上", "いけのうえ")
            + entry("佐藤", "さとう") + entry("園地", "そのち")
        let root = try TemporaryRoot()
        let url = root.url.appendingPathComponent("names.gz")
        try GzipWriter.gzip(Data(text.utf8)).write(to: url)
        let names = try JapaneseNames(url: url, path: "names.gz")
        #expect(
            names.characters == [
                "sonouchi": ["園内"], "toyoura": ["豊浦"], "ikenoue": ["池上"], "sato": ["佐藤"],
                "sonochi": ["園地"],
            ])
    }
}
