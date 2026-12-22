import Testing

@testable import PronounceKit

/// Tests of a favorite's copy (REQ-USR-2, D-251).
internal struct EntryCopyTests {
    /// The word *live*, with two notes, a Wikipedia reference, and an original language.
    ///
    /// - Returns: The entry.
    /// - Throws: `EntryError` for a broken rule.
    private static func live() throws -> Entry {
        try Entry(
            spelling: "live",
            kind: .word,
            pronunciations: [
                Pronunciation(
                    ipa: "laɪv",
                    language: .americanEnglish,
                    label: .american,
                    sources: [SourceCode(rawValue: "wikipedia"), SourceCode(rawValue: "cmudict")],
                    confidence: 0.9,
                    note: "adjective, adverb",
                    references: [
                        SourceReference(source: SourceCode(rawValue: "wikipedia"), text: "Live")
                    ]
                ),
                Pronunciation(
                    ipa: "lɪv",
                    language: .americanEnglish,
                    label: .american,
                    sources: [SourceCode(rawValue: "cmudict")],
                    confidence: 0.75,
                    note: "verb",
                    reviewed: false
                ),
                Pronunciation(
                    ipa: "liːv",
                    language: LanguageTag("de") ?? .americanEnglish,
                    label: .original,
                    sources: [SourceCode(rawValue: "wiktionary")],
                    confidence: 0.75
                ),
            ])
    }

    @Test
    internal func `REQ-USR-2 a copy keeps every field of its entries`() throws {
        let built = try #require(
            WordForms.inflection(spelling: "lives", base: try Self.live(), ending: .plural))
        let peabody = try Entry(
            spelling: "Peabody",
            kind: .place,
            pronunciations: [
                Pronunciation(
                    ipa: "ˈpibədi",
                    language: .americanEnglish,
                    label: .local,
                    sources: [SourceCode(rawValue: "override")],
                    confidence: 1
                )
            ],
            context: "Peabody, Massachusetts",
            detail: "city in Essex County"
        )
        let entries = [try Self.live(), built, peabody]
        #expect(try EntryCopy.entries(from: EntryCopy.text(of: entries)) == entries)
    }

    @Test
    internal func `D-251 a copy is written the same way each time`() throws {
        let text = EntryCopy.text(of: [try Self.live()])
        #expect(text == EntryCopy.text(of: [try Self.live()]))
        #expect(text.hasPrefix(#"[{"context":"","kind":"word","prons":[{"confidence":0.9,"#))
    }

    @Test
    internal func `D-251 a copy that is not one is refused`() {
        #expect(throws: EntryCopyError.notACopy) { try EntryCopy.entries(from: "not JSON") }
        #expect(throws: EntryCopyError.notACopy) { try EntryCopy.entries(from: "[]") }
        #expect(throws: EntryCopyError.notACopy) { try EntryCopy.entries(from: #"[{"a":1}]"#) }
    }

    @Test
    internal func `D-251 a copy with a broken rule or an unknown code is refused`() throws {
        let text = EntryCopy.text(of: [try Self.live()])
        #expect(throws: EntryCopyError.unknownCode("verb")) {
            try EntryCopy.entries(from: text.replacingOccurrences(of: #""word""#, with: #""verb""#))
        }
        #expect(throws: EntryCopyError.unknownCode("loud")) {
            try EntryCopy.entries(
                from: text.replacingOccurrences(of: #""american""#, with: #""loud""#))
        }
        #expect(throws: EntryCopyError.unknownCode("EN")) {
            try EntryCopy.entries(from: text.replacingOccurrences(of: #""de""#, with: #""EN""#))
        }
        #expect(throws: EntryCopyError.invalid(.noSources)) {
            try EntryCopy.entries(
                from: text.replacingOccurrences(of: #"["cmudict"]"#, with: "[]"))
        }
        #expect(throws: EntryCopyError.invalid(.emptyText("spelling"))) {
            try EntryCopy.entries(
                from: text.replacingOccurrences(of: #""spelling":"live""#, with: #""spelling":"""#))
        }
    }

    @Test
    internal func `D-406 a copy keeps whether the AI wrote the detail, and an older copy has none`()
        throws
    {
        let sound = try Pronunciation(
            ipa: "ˈdʒɝməni",
            language: .americanEnglish,
            label: .common,
            sources: [SourceCode(rawValue: "cmudict")],
            confidence: 0.8
        )
        let entry = try Entry(
            spelling: "Germany",
            kind: .place,
            pronunciations: [sound],
            detail: "Country in Europe",
            isDetailFromAI: true
        )
        let text = EntryCopy.text(of: [entry])
        #expect(try EntryCopy.entries(from: text) == [entry])
        let older = text.replacingOccurrences(of: #""detailBy":"ai","#, with: "")
        #expect(older != text)
        let read = try #require(try EntryCopy.entries(from: older).first)
        #expect(read.detail == "Country in Europe")
        #expect(!read.isDetailFromAI)
        // Without a detail there is nothing to mark.
        let bare = try Entry(
            spelling: "Germany", kind: .place, pronunciations: [sound], isDetailFromAI: true)
        #expect(!bare.isDetailFromAI)
    }
}
