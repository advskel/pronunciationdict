import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the names of other languages in Wiktionary: which are read, and which names of the
/// dictionary they join (D-475, REQ-MRG-13).
internal struct WiktionaryNamesTests {
    /// The line of a name in the extract, with the fields the importer reads.
    ///
    /// - Parameters:
    ///   - word: The headword.
    ///   - code: The language's code.
    ///   - category: The category of its one sense.
    ///   - ipa: Its transcriptions.
    ///   - more: Further fields, each with a comma before it.
    /// - Returns: The line.
    private static func line(
        _ word: String,
        _ code: String,
        _ category: String,
        _ ipa: [String] = [],
        more: String = ""
    ) -> Data {
        let sounds = ipa.map { #"{"ipa": "\#($0)"}"# }.joined(separator: ", ")
        return Data(
            (#"{"word": "\#(word)", "pos": "name", "lang_code": "\#(code)", "#
                + #""sounds": [\#(sounds)], "#
                + #""senses": [{"categories": ["\#(category)"], "glosses": ["a name"]}]\#(more)}"#)
                .utf8)
    }

    /// The line of an English name's entry.
    ///
    /// - Parameters:
    ///   - word: The name.
    ///   - gloss: Its gloss.
    ///   - etymology: Its etymology.
    /// - Returns: The line.
    private static func english(_ word: String, _ gloss: String, _ etymology: String = "") -> Data {
        Data(
            (#"{"word": "\#(word)", "pos": "name", "lang_code": "en", "#
                + #""etymology_text": "\#(etymology)", "#
                + #""senses": [{"categories": ["English surnames"], "glosses": ["\#(gloss)"]}]}"#)
                .utf8)
    }

    /// The pass over some lines.
    ///
    /// - Parameter lines: The lines.
    /// - Returns: The pass.
    private static func pass(_ lines: [Data]) -> WiktionaryNamesPass {
        var pass = WiktionaryNamesPass()
        for line in lines {
            pass.read(line)
        }
        return pass
    }

    /// The native forms that some lines give a name of the dictionary.
    ///
    /// - Parameters:
    ///   - name: The name.
    ///   - lines: The lines.
    /// - Returns: Each form's language, spelling, and sound, joined by spaces.
    /// - Throws: An error when the merge fails or makes no such name.
    private static func forms(of name: String, from lines: [Data]) throws -> [String] {
        let pass = pass(lines)
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.nameOrigins = pass.origins
        let native = pass.records().records.map { record in
            SourcedRecord(source: PipelineConstants.wiktionary, record: record, isNativeForm: true)
        }
        let result = try merger.merge(
            [try MergeFixture.name("wikipedia", name, ["ˈmɑɹtən"])] + native)
        #expect(result.entries.count == 1)
        let entry = try #require(result.entries.first?.entry)
        #expect(entry.spelling == name)
        return entry.pronunciations.filter { $0.label == .original }.map { form in
            [form.language.code, form.written?.text ?? "", form.ipa].filter { !$0.isEmpty }
                .joined(separator: " ")
        }
    }

    @Test
    internal func `D-475 Nguyen takes the form of the language its entry names`() throws {
        let forms = try Self.forms(
            of: "Nguyen",
            from: [
                Self.english("Nguyen", "A surname from Vietnamese.", "Borrowed from Vietnamese"),
                Self.line("Nguyen", "cs", "Czech surnames", ["[ˈŋɡuɪjɛn]"]),
                Self.line("Nguyễn", "vi", "Vietnamese surnames", ["[ŋwiən˦ˀ˥]", "[ŋwiəŋ˧˨]"]),
            ])
        // The first, of Hanoi, has the superscript ˀ (REQ-IPA-9, D-499).
        #expect(forms == ["vi Nguyễn ŋwiən˦ˀ˥"])
    }

    @Test
    internal func `D-475 Martin has none, since its entry names no living language`() throws {
        let forms = try Self.forms(
            of: "Martin",
            from: [
                Self.english(
                    "Martin",
                    "A surname.",
                    "From Middle English Martin, from Old French Martin, from Proto-Germanic"
                ),
                Self.line("Martin", "fr", "French surnames", ["/maʁ.tɛ̃/"]),
                Self.line("Martin", "de", "German surnames", ["/ˈmarˌtiːn/"]),
            ])
        #expect(forms.isEmpty)
    }

    @Test
    internal func `D-475 Robert is French where its entry says so`() throws {
        let forms = try Self.forms(
            of: "Robert",
            from: [
                Self.english("Robert", "A male given name from the Germanic languages."),
                Self.english("Robert", "A French surname originating as a patronymic."),
                Self.line("Robert", "fr", "French surnames", ["/ʁɔ.bɛʁ/"]),
                Self.line("Robert", "de", "German male given names", ["/ˈʁoːbɛʁt/"]),
            ])
        #expect(forms == ["fr ʁɔ.bɛʁ"])
    }

    @Test
    internal func `D-475 a name without an English entry takes what there is`() throws {
        let forms = try Self.forms(
            of: "Lisogor",
            from: [
                Self.line(
                    "Лисогор",
                    "ru",
                    "Russian surnames",
                    ["[lʲɪsɐˈɡor]"],
                    more: #", "forms": [{"form": "Lisogór", "tags": ["romanization"]}]"#
                )
            ])
        #expect(forms == ["ru Лисогор lʲɪsɐˈɡor"])
    }

    @Test
    internal func `D-482 the language an English entry names comes first of a name's three`()
        throws
    {
        let others = [
            Self.line("Paz", "tl", "Tagalog surnames", ["/ˈpas/"]),
            Self.line("Paz", "pl", "Polish surnames", ["/ˈpas/"]),
            Self.line("Paz", "cs", "Czech surnames", ["/ˈpas/"]),
            Self.line("Paz", "es", "Spanish surnames", ["/ˈpaθ/"]),
        ]
        let river = Data(
            (#"{"word": "Paz", "pos": "name", "lang_code": "en", "#
                + #""etymology_text": "Borrowed from Spanish Paz.", "#
                + #""senses": [{"categories": ["en:Rivers"], "glosses": ["A river"]}]}"#).utf8)
        let plain = try Self.forms(of: "Paz", from: others)
        let named = try Self.forms(of: "Paz", from: others + [river])
        #expect(plain.count == 3)
        #expect(!plain.contains("es ˈpaθ"))
        #expect(named.count == 3)
        #expect(named.first == "es ˈpaθ")
    }

    @Test
    internal func `D-475 dead languages, renderings, and names without Latin letters give none`() {
        let pass = Self.pass([
            Self.line("Martin", "fro", "Old French surnames"),
            Self.line("Martin", "enm", "Middle English surnames"),
            Self.line("Takahashi", "tl", "Tagalog renderings of Japanese surnames"),
            Self.line("魏", "zh", "Chinese surnames"),
            Self.line("Martinz", "zlw-opl", "Old Polish surnames"),
            Self.line("Xuan", "roa-leo", "Leonese male given names"),
        ])
        #expect(pass.records().records.isEmpty)
        #expect(
            pass.rejects.map(\.reason) == [.noLatinSpelling, .nonstandardLanguage("roa-leo")])
    }

    @Test
    internal func `REQ-GEN-1 only living languages give names to ask about`() {
        let pass = Self.pass([
            Self.line("Berhtamēraz", "gem-pro", "Proto-Germanic male given names"),
            Self.line("BágadaHtah", "xme-old", "Old Median male given names"),
            Self.line("Albiorix", "cel-gau", "Gaulish male given names"),
            Self.line("Bořivoj", "zlw-ocs", "Old Czech male given names"),
            Self.line("Bořivoj", "cs", "Czech male given names"),
            Self.line("Xuan", "roa-leo", "Leonese male given names"),
            Self.line("Fritze", "gmw-ecg", "East Central German surnames"),
        ])
        #expect(Set(pass.latinNames.map(\.text)) == ["Bořivoj", "Xuan", "Fritze"])
    }

    @Test(arguments: [
        ("gem-pro", false), ("cel-bry-pro", false), ("oc-pro", true), ("pro", false),
        ("gmq-osw", false), ("roa-leo", true), ("gmw-ecg", true), ("la", false), ("it", true),
    ])
    internal func `D-475 a reconstructed or dead language is not a living one`(
        _ code: String, _ isLiving: Bool
    ) {
        #expect(WiktionaryLanguage.isLiving(code) == isLiving)
    }

    @Test
    internal func `REQ-ENT-10 a spelling in no script of its language is no native form`() throws {
        let romanized = #", "forms": [{"form": "yūsuf", "tags": ["romanization"]}]"#
        let pass = Self.pass([
            Self.line("יוסף", "ar", "Arabic male given names", more: romanized),
            Self.line("یوسف", "ar", "Arabic male given names", more: romanized),
            Self.line("يوسف", "ar", "Arabic male given names", more: romanized),
            Self.line("یوسف", "fa", "Persian male given names", more: romanized),
            Self.line("ਯੂਸਫ਼", "pa", "Punjabi male given names", more: romanized),
            Self.line("یوسف", "pa", "Punjabi male given names", more: romanized),
            Self.line("Јусуф", "sh", "Serbo-Croatian male given names", more: romanized),
            Self.line("yūsuf", "sh", "Serbo-Croatian male given names"),
        ])
        let record = try #require(pass.records().records.first)
        #expect(
            record.pronunciations.map { "\($0.language.code) \($0.written?.text ?? "")" }
                == ["ar يوسف", "fa یوسف", "pa ਯੂਸਫ਼", "pa یوسف", "sh Јусуф", "sh yūsuf"])
        #expect(pass.rejects.map(\.reason) == [.otherScript("ar"), .otherScript("ar")])
    }

    @Test
    internal func `REQ-ENT-10 a Japanese name has the sound that says it, or none`() {
        let romanized = { (name: String) in
            #", "forms": [{"form": "\#(name)", "tags": ["romanization"]}]"#
        }
        let pass = Self.pass([
            Self.line(
                "上原",
                "ja",
                "Japanese surnames",
                ["[ka̠mʲiha̠ɾa̠]", "[kã̠mba̠ɾɯ̟]"],
                more: romanized("Kanbaru")
            ),
            Self.line(
                "川原", "ja", "Japanese surnames", ["[ka̠β̞a̠ɾa̠]"], more: romanized("Kawahara")),
        ])
        let records = pass.records().records
        #expect(records.map(\.spelling) == ["Kanbaru", "Kawahara"])
        #expect(records.flatMap(\.pronunciations).map(\.ipa) == ["kã̠mba̠ɾɯ̟", ""])
        #expect(
            records.flatMap(\.pronunciations).map(\.written) == [
                NativeSpelling("上原"), NativeSpelling("川原"),
            ])
    }

    @Test
    internal func `REQ-MRG-13 a native form alone makes no entry`() throws {
        let record = try #require(
            Self.pass([Self.line("Strapáč", "sk", "Slovak surnames")]).records().records.first)
        let result = try Merger(names: MergeFixture.names, wordRanks: [:]).merge([
            SourcedRecord(source: PipelineConstants.wiktionary, record: record, isNativeForm: true)
        ])
        #expect(result.entries.isEmpty)
    }

    @Test
    internal func `REQ-GEN-1 a name that Wiktionary only reconstructs is no name (D-521)`() throws {
        // Proto-Germanic, and a Gaulish name that nobody ever wrote so; *Bezded* is Old Slovak and
        // attested, and *Audaburg* is reconstructed too, but Romanian writes it.
        let line = { (word: String, code: String, title: String?) in
            let page = title.map { #", "original_title": "\#($0)/\#(word)""# } ?? ""
            return Data(
                (#"{"word": "\#(word)", "pos": "name", "lang_code": "\#(code)", "#
                    + #""senses": [{"categories": ["\#(code) given names"]}]\#(page)}"#).utf8)
        }
        let pass = Self.pass([
            line("Agiþewaz", "gem-pro", "Reconstruction:Proto-Germanic"),
            line("Katurix", "cel-gau", "Reconstruction:Gaulish"),
            line("Bezded", "zlw-osk", nil), line("Audaburg", "gmw-pro", "Reconstruction:Proto"),
            line("Audaburg", "ro", nil),
        ])
        #expect(pass.reconstructedNames == Set(["Agiþewaz", "Katurix"].map(ExactText.init)))
        #expect(pass.latinNames == [ExactText("Audaburg")])
        var merger = Merger(names: MergeFixture.names, wordRanks: [:])
        merger.reconstructedNames = pass.reconstructedNames.union([ExactText("Koch")])
        merger.reviewed.worldNames = AddedNames(spellings: ["Agiþewaz", "Audaburg", "Koch"])
        let result = try merger.merge(
            try ["Agiþewaz", "Audaburg", "Katurix", "Koch"].map { name in
                try MergeFixture.name("generated", name, ["ˈɑdəˌbʊɹɡ"])
            })
        // *Katurix* was asked for another list, and Americans bear *Koch*, as they do *Wider*.
        #expect(Set(result.entries.map(\.entry.spelling)) == ["Audaburg", "Katurix", "Koch"])
        #expect(result.unwrittenNamesLeftOut == 1)
        #expect(result.generatedPlacesLeftOut == 0)
    }
}
