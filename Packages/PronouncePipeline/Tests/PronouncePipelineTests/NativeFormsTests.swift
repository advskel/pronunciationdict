import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of how the merge settles an entry's native forms (REQ-MRG-13, D-472 to D-475).
internal struct NativeFormsTests {
    /// One native form of a test: its language, its spelling, the traditional one, and its sound.
    internal struct Form {
        /// The language's code.
        internal let code: String

        /// The spelling, if any.
        internal var written: String?

        /// The spelling in traditional characters, if any.
        internal var traditional: String?

        /// The sound, or no text.
        internal var ipa = ""
    }

    /// Makes a record with an American pronunciation and native forms.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - ipa: The American pronunciations.
    ///   - forms: The native forms.
    ///   - kind: The kind.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func record(
        _ source: String,
        _ spelling: String,
        _ ipa: [String],
        _ forms: [Form],
        kind: EntryKind
    ) throws -> SourcedRecord {
        let natives = try forms.map { form in
            RecordPronunciation(
                ipa: form.ipa,
                language: try #require(LanguageTag(form.code)),
                label: .original,
                written: form.written.map { NativeSpelling($0, traditional: form.traditional) }
            )
        }
        return MergeFixture.make(
            source,
            try Record(
                spelling: spelling,
                kind: kind,
                pronunciations: ipa.map { RecordPronunciation(ipa: $0) } + natives
            ))
    }

    /// Makes a name's record with an American pronunciation and native forms.
    ///
    /// - Parameters:
    ///   - source: The source's code.
    ///   - spelling: The spelling.
    ///   - ipa: The American pronunciations.
    ///   - forms: The native forms.
    /// - Returns: The record.
    /// - Throws: `RecordError` for a record that breaks a rule.
    internal static func record(
        _ source: String, _ spelling: String, _ ipa: [String], _ forms: [Form]
    ) throws -> SourcedRecord {
        try record(source, spelling, ipa, forms, kind: .name)
    }

    /// An entry's native forms, each as its language, spelling, traditional spelling, and sound.
    ///
    /// - Parameters:
    ///   - records: The records of one spelling.
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    /// - Returns: The forms, in the entry's order.
    /// - Throws: An error when the merge fails or makes no such entry.
    internal static func forms(
        _ records: [SourcedRecord], _ spelling: String, kind: EntryKind
    ) throws -> [String] {
        let entry = try #require(
            MergeFixture.entry(try MergeFixture.merge(records), spelling, kind))
        return entry.pronunciations.filter { !$0.language.isAmericanEnglish }.map { form in
            [
                form.language.code, form.written?.text ?? "-", form.written?.traditional ?? "-",
                form.ipa,
            ].joined(separator: " ").trimmingCharacters(in: .whitespaces)
        }
    }

    /// A name's native forms, as the other function gives them.
    ///
    /// - Parameters:
    ///   - records: The records of the name.
    ///   - spelling: The spelling.
    /// - Returns: The forms, in the entry's order.
    /// - Throws: An error when the merge fails or makes no such name.
    internal static func forms(
        _ records: [SourcedRecord], _ spelling: String
    ) throws -> [String] {
        try forms(records, spelling, kind: .name)
    }

    @Test
    internal func `REQ-MRG-13 a spelling from one source joins the sound of another`() throws {
        let records = try [
            Self.record(
                "wikipedia", "Takahashi", ["tɑkɑˈhɑʃi"], [Form(code: "ja", ipa: "ta̠ka̠ha̠ɕi")]),
            Self.record("wikidata", "Takahashi", [], [Form(code: "ja", written: "高橋")]),
        ]
        #expect(try Self.forms(records, "Takahashi") == ["ja 高橋 - ta̠ka̠ha̠ɕi"])
        let entry = try #require(
            MergeFixture.entry(try MergeFixture.merge(records), "Takahashi", .name))
        #expect(entry.pronunciations.last?.sources.map(\.rawValue) == ["wikipedia", "wikidata"])
        #expect(entry.pronunciations.last?.reviewed == true)
    }

    @Test
    internal func `REQ-MRG-13 a sound takes no other spelling where the entry's own is one`()
        throws
    {
        let records = try [
            Self.record(
                "generated", "Chlebus", ["ˈklɛbəs"], [Form(code: "pl", ipa: "ˈxlɛ.bus")]),
            Self.record(
                "wikidata", "Chlebus", [], [Form(code: "pl", written: "Chlebus", ipa: "ˈxlɛ.bus")]
            ),
            Self.record(
                "wikidata", "Chlebuś", [], [Form(code: "pl", written: "Chlebuś", ipa: "ˈxlɛ.buɕ")]
            ),
        ]
        let forms = try Self.forms(records, "Chlebus")
        #expect(Set(forms) == ["pl - - ˈxlɛ.bus", "pl Chlebuś - ˈxlɛ.buɕ"])
    }

    @Test
    internal func `REQ-MRG-13 D-481 the AI's sound gives way to a source's in its language`()
        throws
    {
        let generated = try Self.record(
            "generated", "Chlebowicz", ["kləˈboʊvɪtʃ"], [Form(code: "pl", ipa: "xlɛˈbɔvit͡ʂ")])
        let other = try Self.record(
            "wikidata", "Chlebowicz", [], [Form(code: "pl", ipa: "xlɛˈbɔ.vit͡ʂ")])
        #expect(try Self.forms([generated, other], "Chlebowicz") == ["pl - - xlɛˈbɔ.vit͡ʂ"])
        let spelled = try Self.record(
            "wikidata",
            "Chlebowicz",
            [],
            [Form(code: "pl", written: "Chlebówicz", ipa: "xlɛˈbɔvit͡ʂ")]
        )
        #expect(
            try Self.forms([generated, spelled], "Chlebowicz") == ["pl Chlebówicz - xlɛˈbɔvit͡ʂ"])
        #expect(try Self.forms([generated], "Chlebowicz") == ["pl - - xlɛˈbɔvit͡ʂ"])
    }

    @Test
    internal func `REQ-MRG-13 a sound only the AI gives is not reviewed beside a sourced spelling`()
        throws
    {
        let records = try [
            Self.record(
                "generated", "Lisohor", ["ˈlisoʊˌhɔɹ"], [Form(code: "uk", ipa: "lisoˈɦɔr")]),
            Self.record("wikidata", "Lisohor", [], [Form(code: "uk", written: "Лісогор")]),
        ]
        let entry = try #require(
            MergeFixture.entry(try MergeFixture.merge(records), "Lisohor", .name))
        #expect(entry.pronunciations.last?.written?.text == "Лісогор")
        #expect(entry.pronunciations.last?.reviewed == false)
    }

    @Test
    internal func `REQ-MRG-13 a spelling that differs only in capitals is not kept`() throws {
        let polish = try Self.record(
            "wikipedia",
            "Kowalczyk",
            ["koʊˈwɑltʃɪk"],
            [Form(code: "pl", written: "kowalczyk", ipa: "kɔˈval.t͡ʂɘk")]
        )
        #expect(try Self.forms([polish], "Kowalczyk") == ["pl - - kɔˈval.t͡ʂɘk"])
        let slovak = try Self.record(
            "generated", "Strapáč", ["ˈstɹɑpɑtʃ"], [Form(code: "sk", written: "Strapáč")])
        #expect(try Self.forms([slovak], "Strapáč") == ["sk - -"])
    }

    @Test
    internal func `REQ-MRG-13 the AI's form gives way to a source's`() throws {
        let generated = try Self.record(
            "generated",
            "Rizwan",
            ["ɹɪzˈwɑn"],
            [Form(code: "ar", written: "رضوان", ipa: "ridˈwaːn")]
        )
        let otherLanguage = try Self.record(
            "wikidata", "Rizwan", [], [Form(code: "ur", written: "رضوان")])
        // A source says the name in American English, so the AI's language says nothing of it.
        let said = try Self.record("wikipedia", "Rizwan", ["ɹɪzˈwɑn"], [])
        #expect(try Self.forms([said, generated, otherLanguage], "Rizwan") == ["ur رضوان -"])
        let otherSpelling = try Self.record(
            "wikidata", "Rizwan", [], [Form(code: "ar", written: "رِضوان")])
        #expect(
            try Self.forms([generated, otherSpelling], "Rizwan") == ["ar رِضوان - ridˈwaːn"])
        #expect(try Self.forms([generated], "Rizwan") == ["ar رضوان - ridˈwaːn"])
    }

    @Test
    internal func `P-ENT-8 P-ENT-9 a name keeps three spellings and three languages`() throws {
        let american = try Self.record("generated", "Wei", ["weɪ"], [])
        let spellings = try Self.record(
            "wikidata",
            "Wei",
            [],
            [
                Form(code: "zh", written: "魏"),
                Form(code: "zh", written: "韦", traditional: "韋"),
                Form(code: "zh", written: "伟", traditional: "偉"),
                Form(code: "zh", written: "维", traditional: "維"),
            ]
        )
        #expect(try Self.forms([american, spellings], "Wei") == ["zh 魏 -", "zh 韦 韋", "zh 伟 偉"])
        let languages = try Self.record(
            "wikidata",
            "Wei",
            [],
            [
                Form(code: "ru", written: "Вэй"), Form(code: "zh", written: "魏"),
                Form(code: "ko", written: "웨이"), Form(code: "ja", written: "ウェイ"),
            ]
        )
        #expect(
            try Self.forms([american, languages], "Wei") == ["ru Вэй -", "zh 魏 -", "ko 웨이 -"])
        let limits = NativeForms(
            of: try MergeFixture.units([american, spellings]),
            spelling: "Wei",
            kind: .name,
            view: .card
        )
        #expect(limits.overLimit == 1)
    }

    @Test
    internal func `REQ-MRG-13 what the category step makes a word gets no native form`() throws {
        let records = try [
            Self.record("moby", "A-line", ["ˈeɪˌlaɪn"], []),
            Self.record("wikidata", "Aline", [], [Form(code: "ru", written: "Алин")]),
        ]
        let result = try CategoryFixture.merge(
            records, "A-line", [CategoryFixture.meaning(.word, "ˈeɪˌlaɪn")])
        let word = try #require(MergeFixture.entry(result, "A-line", .word))
        #expect(word.pronunciations.map(\.label) == [.common])
    }

    @Test
    internal func `REQ-MRG-13 a word keeps every original it has`() throws {
        let forms = ["fr", "it", "es", "pt"].map { Form(code: $0, ipa: "kaˈfe") }
        let word = try Self.record("wiktionary", "cafe", ["kæˈfeɪ"], forms, kind: .word)
        #expect(try Self.forms([word], "cafe", kind: .word).count == forms.count)
    }

    @Test
    internal func `REQ-MRG-13 a sound stays with the spelling it belongs to`() throws {
        let records = try [
            Self.record(
                "wikipedia",
                "Wei",
                ["weɪ"],
                [
                    Form(code: "zh", written: "魏", ipa: "weɪ̯˥˩"),
                    Form(code: "zh", written: "韦", traditional: "韋", ipa: "weɪ̯˧˥"),
                ]
            ),
            Self.record(
                "wikidata",
                "Wei",
                [],
                [
                    Form(code: "zh", written: "韦", traditional: "韋"),
                    Form(code: "zh", written: "魏"),
                ]
            ),
        ]
        #expect(try Self.forms(records, "Wei") == ["zh 韦 韋 weɪ̯˧˥", "zh 魏 - weɪ̯˥˩"])
    }

    @Test
    internal func `REQ-MRG-4 a native spelling without a sound leaves the labels as they were`()
        throws
    {
        let records = try [
            Self.record("wikipedia", "Hakim", ["hɑˈkim", "hæˈkim"], []),
            Self.record("wikidata", "Hakim", [], [Form(code: "ar", written: "حكيم")]),
        ]
        let entry = try #require(
            MergeFixture.entry(try MergeFixture.merge(records), "Hakim", .name))
        #expect(entry.pronunciations.map(\.label) == [.common, .also, .original])
    }
}
