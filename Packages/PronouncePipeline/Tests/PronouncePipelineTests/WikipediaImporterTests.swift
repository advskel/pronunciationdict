import Foundation
import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the Wikipedia importer on responses cut from the snapshot (`05` §3, D-155 to D-167).
internal struct WikipediaImporterTests {
    /// The fixture's import, read once.
    private static let result: ImportResult = {
        let url = Fixture.folder.appendingPathComponent("wikipedia.jsonl.gz")
        return (try? WikipediaImporter().importRows(at: url, file: "wikipedia.jsonl.gz"))
            ?? ImportResult(
                rowsRead: 0, records: [], rejects: [], nullsSkipped: 0, flapsWithoutT: [])
    }()

    /// The records of one article.
    ///
    /// - Parameter title: The article's title.
    /// - Returns: Its records.
    private static func records(_ title: String) -> [Record] {
        result.records.filter { $0.reference == title }
    }

    /// The reasons an article's templates were rejected or skipped.
    ///
    /// - Parameter title: The article's title.
    /// - Returns: The reasons' descriptions.
    private static func reasons(_ title: String) -> [String] {
        result.rejects.filter { $0.location == title }.map(\.reason.description)
    }

    /// Imports one page made in the test.
    ///
    /// - Parameters:
    ///   - title: The article's title.
    ///   - lead: The lead's wikitext.
    ///   - shortDescription: The short description, if any.
    /// - Returns: The import's result.
    /// - Throws: An error when the page cannot be made.
    private static func imported(
        title: String, lead: String, shortDescription: String? = nil
    ) throws -> ImportResult {
        var page: [String: Any] = [
            "title": title, "revisions": [["slots": ["main": ["content": lead]]]],
        ]
        if let shortDescription {
            page["pageprops"] = ["wikibase-shortdesc": shortDescription]
        }
        let data = try JSONSerialization.data(withJSONObject: page)
        let decoded = try JSONDecoder().decode(WikipediaPage.self, from: data)
        return WikipediaImporter().importPages([decoded])
    }

    @Test
    internal func `D-155 every page of the snapshot is read`() {
        #expect(Self.result.rowsRead == 15)
    }

    @Test
    internal func `D-157 a place has its title as context and its short description as detail`()
        throws
    {
        let peabody = try #require(Self.records("Peabody, Massachusetts").first)
        #expect(peabody.spelling == "Peabody")
        #expect(peabody.kind == .place)
        #expect(peabody.context == "Peabody, Massachusetts")
        #expect(peabody.detail == "City in Massachusetts, United States")
        #expect(peabody.pronunciations.map(\.ipa) == ["ˈpibədi"])
        #expect(peabody.pronunciations.first?.label == nil)
    }

    @Test
    internal func `D-411 a page that lists things about its subject is named for the subject`()
        throws
    {
        for title in ["List of cemeteries in Idaho", "Outline of Idaho", "Names of Idaho"] {
            let read = try Self.imported(
                title: title,
                lead: "Cemeteries in '''Idaho''' ({{IPAc-en|ˈ|aɪ|d|ə|h|oʊ}}) are many.",
                shortDescription: "None"
            )
            let record = try #require(read.records.first)
            #expect(record.spelling == "Idaho")
            #expect(record.context == "Idaho")
            #expect(record.detail == nil)
            #expect(record.reference == title)
        }
    }

    @Test
    internal func `D-162 a locally label in IPA gives a local pronunciation`() throws {
        let worcester = try #require(Self.records("Worcester, Massachusetts").first)
        #expect(worcester.pronunciations.map(\.ipa) == ["ˈwʊstɚ", "ˈwɪstə"])
        #expect(worcester.pronunciations.map(\.label) == [nil, .local])
    }

    @Test
    internal func `D-162 a local label in IPAc-en gives a local pronunciation`() throws {
        let boise = try #require(Self.records("Boise, Idaho").first)
        #expect(boise.pronunciations.map(\.ipa) == ["ˈbɔɪsi"])
        #expect(boise.pronunciations.first?.label == .local)
        // D-78: the unstressed BOY-zee form is refused, not guessed.
        #expect(Self.reasons("Boise, Idaho").contains { $0.contains("noPrimaryStress") })
    }

    @Test
    internal func `D-157 a person has the article's title as context, spelled by REQ-IMP-4`()
        throws
    {
        let koch = try #require(Self.records("Ed Koch").first)
        #expect(koch.spelling == "Koch")
        #expect(koch.kind == .person)
        #expect(koch.context == "Ed Koch")
        #expect(koch.detail == "Mayor of New York City from 1978 to 1989")
        #expect(koch.pronunciations.map(\.ipa) == ["kɑtʃ"])
    }

    @Test
    internal func `D-160 a name article gives a name without context or detail`() throws {
        let koch = try #require(Self.records("Koch (surname)").first)
        #expect(koch.kind == .name)
        #expect(koch.context.isEmpty)
        #expect(koch.detail == nil)
        #expect(koch.reference == "Koch (surname)")
        #expect(koch.pronunciations.map(\.ipa).contains("kɑtʃ"))
    }

    @Test
    internal func `D-166 a template in an infobox field takes the lead's first bold term`()
        throws
    {
        let thusnelda = try #require(Self.records("219 Thusnelda").first)
        #expect(thusnelda.spelling == "219 Thusnelda" || thusnelda.spelling == "Thusnelda")
        #expect(thusnelda.kind == .science)
        let siobhan = try #require(Self.records("Siobhan").first)
        #expect(siobhan.kind == .name)
        #expect(siobhan.spelling.hasPrefix("Siobh"))
        let diltiazem = try #require(Self.records("Diltiazem").first)
        #expect(diltiazem.spelling.lowercased() == "diltiazem")
    }

    @Test
    internal func `D-161 a partial variant is skipped and the full one kept`() throws {
        let oregon = try #require(Self.records("Oregon").first)
        #expect(oregon.pronunciations.map(\.ipa) == ["ˈɔɹɪɡən"])
        #expect(Self.reasons("Oregon").contains("partial pronunciation (D-161)"))
    }

    @Test
    internal func `D-161 a template marked British only is skipped`() {
        #expect(Self.reasons("Carmarthen").contains("British only (`05` §3)"))
    }

    @Test
    internal func `D-162 another English region is read only when labeled local`() throws {
        let toronto = try #require(Self.records("Toronto").first)
        #expect(toronto.pronunciations.contains { $0.ipa == "təˈɹɑnoʊ" && $0.label == .local })
        #expect(Self.reasons("Toronto").contains("another English region, en-CA (D-162)"))
        #expect(Self.reasons("Ponce, Puerto Rico").contains("another language, es-419 (D-162)"))
    }

    @Test
    internal func `D-167 a disambiguation page is skipped`() {
        #expect(Self.records("Cholmondeley").isEmpty)
        #expect(Self.reasons("Cholmondeley") == ["disambiguation page (D-167)"])
    }

    @Test
    internal func `D-158 every record carries its article's title`() {
        #expect(Self.result.records.allSatisfy { $0.reference != nil })
    }

    @Test
    internal func `D-167 the infoboxes are counted with their kinds`() {
        #expect(Self.result.infoboxes["settlement"]?.kinds.keys.sorted() == [.place])
        #expect(Self.result.infoboxes["officeholder"]?.kinds.keys.sorted() == [.person])
        #expect(Self.result.infoboxes["settlement"]?.count ?? 0 >= 3)
    }

    @Test
    internal func `D-164 an okina spelling is kept and folds as an apostrophe`() throws {
        let kauai = try #require(Self.records("Kauaʻi").first)
        #expect(kauai.spelling == "Kauaʻi")
        #expect(SpellingKeys.searchKey(kauai.spelling) == "kauai")
    }

    @Test
    internal func `REQ-PIPE-3 a snapshot line that is not an answer is refused`() throws {
        let root = try TemporaryRoot()
        try root.write(try GzipWriter.gzip(Data("not json\n".utf8)), to: "w.gz")
        #expect(throws: PipelineError.self) {
            try WikipediaImporter().importRows(
                at: root.url.appendingPathComponent("w.gz"), file: "w")
        }
    }
    @Test
    internal func `D-203 of an infobox only the pronunciation field is read`() throws {
        let lead =
            "{{Infobox planet|adjectives={{IPAc-en|j|ʊ|ˈ|r|oʊ|p|ən}}"
            + "|pronunciation={{IPAc-en|j|ʊ|ˈ|r|oʊ|p|ə}}}}\n'''Europa''' is a moon."
        let imported = try Self.imported(title: "Europa (moon)", lead: lead)
        #expect(imported.records.flatMap(\.pronunciations).map(\.ipa) == ["jʊˈɹoʊpə"])
        #expect(imported.rejects.map(\.reason) == [.infoboxField("adjectives")])
    }

    @Test
    internal func `D-204 a person is sought in the title first`() throws {
        let lead =
            "{{Infobox person}}\n'''Robert Allen Dylan''' ({{IPAc-en|ˈ|b|ɒ|b|_|ˈ|d|ɪ|l|ən}})"
            + " is a singer."
        let imported = try Self.imported(title: "Bob Dylan (singer)", lead: lead)
        #expect(imported.records.map(\.spelling) == ["Bob Dylan"])
    }

    @Test
    internal func `D-222 a short description that fails the text check is left out`() throws {
        let lead = "'''Peabody''' ({{IPAc-en|ˈ|p|iː|b|ə|d|i}}) is a city."
        let imported = try Self.imported(
            title: "Peabody, Massachusetts",
            lead: lead,
            shortDescription: "City in\u{7} Massachusetts"
        )
        #expect(imported.records.map(\.spelling) == ["Peabody"])
        #expect(imported.records.first?.detail == nil)
        #expect(imported.rejects.map(\.reason) == [.detailDropped])
    }

    @Test(arguments: [
        "Set index of articles on Greek mythology", "Surname list", "Name list",
        "Disambiguation article", "Star disambiguation page",
        "Disambiguation link for various Greek mythological figures",
        "Index of plants with the same common name",
        "List of mountains with the same or similar names",
        "Navigational template showing Odrysian kings", "Page discussing the FIBA World Congress",
        "Prosopographical list of female relatives of Roman Emperor Hadrian",
        "Series of articles on the British WW1 General",
        "Topical index of English Wikipedia articles about the Houthis",
    ])
    internal func `D-455 a short description of the page is left out and the record kept`(
        description: String
    ) throws {
        let lead = "'''Medon''' ({{IPAc-en|ˈ|m|iː|d|ɒ|n}}) is several people."
        let imported = try Self.imported(
            title: "Medon (mythology)", lead: lead, shortDescription: description)
        #expect(imported.records.map(\.spelling) == ["Medon"])
        #expect(imported.records.first?.detail == nil)
        #expect(imported.rejects.map(\.reason) == [.detailDropped])
    }

    @Test(arguments: [
        "Russian-American engineer and Wikimedian", "Several figures in Greek mythology",
        "Set of mythological Greek characters", "American stock market index",
        "Central Asian article of clothing", "Variant of most open party list voting",
        "Outline and summary of topics to be covered in a training course",
        "Chinese wiki-based online encyclopedia", "American Wikipedia editor (born 1984)",
    ])
    internal func `D-455 a short description of the thing stays`(description: String) throws {
        let lead = "'''Medon''' ({{IPAc-en|ˈ|m|iː|d|ɒ|n}}) is a thing."
        let imported = try Self.imported(
            title: "Medon (mythology)", lead: lead, shortDescription: description)
        #expect(imported.records.first?.detail == description)
        #expect(imported.rejects.isEmpty)
    }

    @Test
    internal func `D-190 t and ʃ as two tokens are one sound unless the spelling has t sh`()
        throws
    {
        let bitch = try Self.imported(
            title: "Bitch", lead: "'''Bitch''' ({{IPAc-en|ˈ|b|ɪ|t|ʃ}}) is a word.")
        #expect(bitch.records.flatMap(\.pronunciations).map(\.ipa) == ["bɪtʃ"])
        let nutshell = try Self.imported(
            title: "Nutshell", lead: "'''Nutshell''' ({{IPAc-en|ˈ|n|ʌ|t|ʃ|ɛ|l}}) is a word.")
        #expect(nutshell.records.flatMap(\.pronunciations).map(\.ipa) == ["ˈnʌt.ʃɛl"])
    }
}
