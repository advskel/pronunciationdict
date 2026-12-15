import Testing

@testable import PronounceKit

/// Tests of the pronunciation (`04` §1).
internal struct PronunciationTests {
    /// A source that is not the override list.
    private static let wiktionary = [SourceCode(rawValue: "wiktionary")]

    /// French, for an original-language pronunciation.
    private static let french = LanguageTag("fr")

    /// The error making a pronunciation throws.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - language: Its language.
    ///   - label: Its label.
    ///   - sources: Its sources.
    ///   - confidence: Its confidence.
    /// - Returns: The error, or nil when it is valid.
    private static func error(
        _ ipa: String,
        language: LanguageTag? = .americanEnglish,
        label: PronunciationLabel = .common,
        sources: [SourceCode] = wiktionary,
        confidence: Double = 0.75
    ) -> EntryError? {
        do {
            _ = try Pronunciation(
                ipa: ipa,
                language: language ?? .americanEnglish,
                label: label,
                sources: sources,
                confidence: confidence
            )
            return nil
        } catch {
            return error
        }
    }

    @Test
    internal func `REQ-ENT-3 a pronunciation has its fields`() throws {
        let pron = try Pronunciation(
            ipa: "ˈpibədi",
            language: .americanEnglish,
            label: .aiAnswer,
            sources: [SourceCode(rawValue: "generated")],
            confidence: 0.4,
            note: "noun",
            reviewed: false
        )
        #expect(pron.ipa == "ˈpibədi")
        #expect(pron.language == .americanEnglish)
        #expect(pron.label == .aiAnswer)
        #expect(pron.note == "noun")
        #expect(pron.sources.map(\.description) == ["generated"])
        #expect(pron.confidence == 0.4)
        #expect(!pron.reviewed)
        #expect(pron.americanIPA?.text == "ˈpibədi")
    }

    @Test
    internal func `REQ-ENT-3 a pronunciation has a source and a confidence from 0 to 1`() {
        #expect(Self.error("ˈpibədi", sources: []) == .noSources)
        #expect(Self.error("ˈpibədi", confidence: 1.5) == .confidenceOutOfRange(1.5))
        #expect(Self.error("ˈpibədi", confidence: -0.1) == .confidenceOutOfRange(-0.1))
        #expect(Self.error("ˈpibədi", confidence: 1) == nil)
        #expect(Self.error("ˈpibədi", confidence: 0) == nil)
    }

    @Test
    internal func `REQ-DB-10 a pronunciation keeps its sources' references in order`() throws {
        let wikipedia = SourceCode(rawValue: "wikipedia")
        let surname = SourceReference(source: wikipedia, text: "Jordan (surname)")
        let given = SourceReference(source: wikipedia, text: "Jordan (given name)")
        let pron = try Pronunciation(
            ipa: "ˈdʒɔɹdən",
            language: .americanEnglish,
            label: .common,
            sources: [wikipedia],
            confidence: 0.85,
            references: [surname, given]
        )
        #expect(pron.references == [given, surname])
        #expect(
            try Pronunciation(
                ipa: "ˈdʒɔɹdən",
                language: .americanEnglish,
                label: .common,
                sources: [wikipedia],
                confidence: 0.85
            )
            .references.isEmpty)
    }

    @Test
    internal func `REQ-DB-10 a reference is not empty, repeated, or of another source`() {
        let wikipedia = SourceCode(rawValue: "wikipedia")
        let cases = [
            [SourceReference(source: wikipedia, text: "")],
            [
                SourceReference(source: wikipedia, text: "A"),
                SourceReference(source: wikipedia, text: "A"),
            ],
            [SourceReference(source: SourceCode(rawValue: "voa"), text: "A")],
        ]
        for references in cases {
            #expect(throws: EntryError.invalidReference(references[references.count - 1])) {
                try Pronunciation(
                    ipa: "ˈdʒɔɹdən",
                    language: .americanEnglish,
                    label: .common,
                    sources: [wikipedia],
                    confidence: 0.85,
                    references: references
                )
            }
        }
    }

    @Test
    internal func `REQ-ENT-4 an American pronunciation is valid American IPA`() {
        #expect(Self.error("ˈpibədi") == nil)
        #expect(Self.error("pˈibədi") == .notStoredForm("ˈpibədi"))
        #expect(Self.error("/ˈpibədi/") == .invalidAmericanIPA(.unknownSymbol("/")))
    }

    @Test
    internal func `REQ-ENT-4 another language is original-language IPA`() throws {
        let pron = try Pronunciation(
            ipa: "ʁəˈne",
            language: #require(Self.french),
            label: .original,
            sources: Self.wiktionary,
            confidence: 0.75
        )
        #expect(pron.americanIPA == nil)
        let decomposed = Self.error("ʁe\u{0301}", language: Self.french, label: .original)
        #expect(decomposed == .notStoredForm("ʁ\u{00E9}"))
        let digit = Self.error("ʁə1", language: Self.french, label: .original)
        #expect(digit == .invalidOriginalIPA(.disallowedSymbol("1")))
    }

    @Test
    internal func `REQ-ENT-3 a pronunciation names each source once (R1-20)`() {
        let wikipedia = SourceCode(rawValue: "wikipedia")
        #expect(
            Self.error("ˈpibədi", sources: [wikipedia, .override, wikipedia])
                == .repeatedSource(wikipedia))
        #expect(Self.error("ˈpibədi", sources: [wikipedia, .override]) == nil)
    }

    @Test
    internal func `REQ-DB-10 a reference passes the text rules of a record (R1-20)`() {
        let wikipedia = SourceCode(rawValue: "wikipedia")
        for text in ["", " ", " Jordan", "Jordan ", "Jor\ndan", "Jor\u{0000}dan"] {
            let reference = SourceReference(source: wikipedia, text: text)
            do {
                _ = try Pronunciation(
                    ipa: "ˈdʒɔɹdən",
                    language: .americanEnglish,
                    label: .common,
                    sources: [wikipedia],
                    confidence: 0.85,
                    references: [reference]
                )
                Issue.record("\(text.debugDescription) was accepted")
            } catch {
                #expect(error == .invalidReference(reference))
            }
        }
    }

    @Test
    internal func `REQ-ENT-7 original labels exactly the other language`() {
        #expect(Self.error("ˈpibədi", label: .original) == .labelContradictsLanguage)
        #expect(
            Self.error("ʁəˈne", language: Self.french, label: .american)
                == .labelContradictsLanguage)
        #expect(Self.error("ʁəˈne", language: Self.french, label: .original) == nil)
        #expect(Self.error("ˈpibədi", label: .american) == nil)
    }

    @Test
    internal func `REQ-IPA-10 local, own, and override pronunciations keep the vowel before r`() {
        #expect(Self.error("ˈmæɹi") == .notStoredForm("ˈmɛɹi"))
        #expect(Self.error("ˈmæɹi", label: .local) == nil)
        #expect(Self.error("ˈmæɹi", label: .own) == nil)
        #expect(Self.error("ˈmæɹi", sources: [.override]) == nil)
        #expect(Self.error("ˈmɛɹi", label: .local) == nil)
    }

    @Test
    internal func `D-151 a pronunciation in English, und, mul, or zxx is no original`() {
        for code in ["en", "en-GB", "und", "mul", "zxx"] {
            #expect(
                Self.error("kɔx", language: LanguageTag(code), label: .original)
                    == .notOriginalLanguage(code), "\(code)")
        }
        #expect(Self.error("kɔx", language: LanguageTag("de"), label: .original) == nil)
        #expect(Self.error("kɑtʃ") == nil)
    }
}
