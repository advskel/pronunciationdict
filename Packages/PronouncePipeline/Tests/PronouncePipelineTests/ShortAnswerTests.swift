import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the short answer form (REQ-GEN-12, D-502).
internal struct ShortAnswerTests {
    /// The record of an answer.
    ///
    /// - Parameters:
    ///   - line: The answer.
    ///   - name: The name asked.
    /// - Returns: The record, or nil when the answer is no record.
    private static func record(_ line: String, _ name: String) -> Record? {
        guard case .record(let record) = ShortAnswer.read(line, for: name) else {
            return nil
        }
        return record
    }

    @Test
    internal func `REQ-GEN-12 every field of a short answer is read`() throws {
        let line = "Ishiguro|ˌɪʃɪˈɡʊɹoʊ|ja|石黒|iɕiɡɯɾo"
        let record = try #require(Self.record(line, "Ishiguro"))
        #expect(record.spelling == "Ishiguro")
        #expect(record.kind == .name)
        #expect(record.pronunciations.map(\.ipa) == ["ˌɪʃɪˈɡʊɹoʊ", "iɕiɡɯɾo"])
        #expect(record.pronunciations[1].language.code == "ja")
        #expect(record.pronunciations[1].written?.text == "石黒")
        #expect(ShortAnswer.record(record).line(for: "Ishiguro") == line)
    }

    @Test
    internal func `REQ-GEN-12 an answer may leave out the native spelling, the sound, or both`() {
        // The language alone is kept too, as `world-names` keeps it (D-479).
        let bare = Self.record("Brzezicki|bɹəˈzɪtski|pl||", "Brzezicki")?.pronunciations.last
        #expect(bare?.language.code == "pl")
        #expect(bare?.ipa.isEmpty == true)
        #expect(
            Self.record("Brzezicki|bɹəˈzɪtski|pl||bʐɛˈʑit͡skʲi", "Brzezicki")?
                .pronunciations.last?.written == nil)
        #expect(
            Self.record("Ishiguro|ˌɪʃɪˈɡʊɹoʊ|ja|石黒|", "Ishiguro")?
                .pronunciations.last?.written?.text == "石黒")
        #expect(Self.record("Whitcombe|ˈwɪtkəm|en||", "Whitcombe")?.pronunciations.count == 1)
    }

    @Test
    internal func `REQ-GEN-12 D-479 a native spelling in the wrong script costs only itself`() {
        let record = Self.record("Kovalchuk|ˌkoʊvəlˈtʃuk|uk|石黒|kowɐlʲˈt͡ʃuk", "Kovalchuk")
        #expect(record?.pronunciations.count == 2)
        #expect(record?.pronunciations.last?.written == nil)
    }

    @Test
    internal func `REQ-GEN-12 a hyphen says that the line is no name`() {
        #expect(ShortAnswer.read("Xhfgr|-|||", for: "Xhfgr") == .noName)
        #expect(ShortAnswer.noName.line(for: "Xhfgr") == "Xhfgr|-|||")
        #expect(ShortAnswer.read("Xhfgr|-|hi||", for: "Xhfgr") == .refused)
    }

    @Test(arguments: [
        "Ishiguro|ˌɪʃɪˈɡʊɹoʊ|ja|石黒", "Ishiguro|ˌɪʃɪˈɡʊɹoʊ|ja|石黒|iɕiɡɯɾo|", "Ishiguro",
        "Ishiguro||ja|石黒|", "Ishiguro|ˌɪʃɪˈɣʊɹoʊ|ja||", "Ishigura|ˌɪʃɪˈɡʊɹoʊ|ja||",
        "Ishiguro|iʃiɡuro|ja||",
    ])
    internal func `REQ-GEN-12 a wrong number of fields, name, or symbol is refused`(_ line: String)
    {
        #expect(ShortAnswer.read(line, for: "Ishiguro") == .refused)
    }

    @Test(arguments: [(399, true), (400, true), (401, false)])
    internal func `P-GEN-13 a line of more than 400 characters is refused`(
        length: Int, isRead: Bool
    ) {
        let line = "Ishiguro|ˌɪʃɪˈɡʊɹoʊ|ja|石黒|iɕiɡɯɾo"
        let long = line + String(repeating: " ", count: length - line.count)
        #expect((Self.record(long, "Ishiguro") != nil) == isRead)
    }

    @Test(arguments: [
        ("Katumbu|kəˈtumbu|sw||", true), ("Aniwada|ˌɑniˈwɑdə|||", true), ("Xqz|-|||", false),
        ("Savcı|?|||", false),
    ])
    internal func `REQ-GEN-12 a saved line says whether its name has an answer`(
        line: String, isAnswered: Bool
    ) {
        #expect(ShortAnswer.isAnswered(line) == isAnswered)
    }
}
