import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of reading a lead's wikitext: templates, bold terms, plain text, kinds, and the
/// pronunciation templates (`05` §3, D-156, D-161, D-162, D-167).
internal struct WikitextTests {
    /// The templates of some wikitext.
    ///
    /// - Parameter text: The wikitext.
    /// - Returns: Its templates.
    private static func templates(_ text: String) -> [WikiTemplate] {
        Wikitext.templates(in: Array(text))
    }

    /// The one template of some wikitext.
    ///
    /// - Parameter text: The wikitext.
    /// - Returns: Its first template.
    /// - Throws: An error when it has none.
    private static func template(_ text: String) throws -> WikiTemplate {
        try #require(templates(text).first)
    }

    @Test
    internal func `D-156 comments are removed, even unclosed ones`() {
        #expect(Wikitext.withoutComments("a<!-- {{IPAc-en|x}} -->b") == "ab")
        #expect(Wikitext.withoutComments("a<!-- open") == "a")
    }

    @Test
    internal func `D-156 templates nest and keep their parameters`() {
        let found = Self.templates(
            "{{Infobox person|name=Ed|pronunciation={{IPAc-en|k|ɒ|tʃ}}}} '''Ed''' "
                + "{{IPA|en|ˈɛd|label=locally}} [[a|b]]")
        #expect(found.map(\.name) == ["Infobox person", "IPAc-en", "IPA"])
        #expect(found[1].depth == 1)
        #expect(found[1].outermost == "Infobox person")
        #expect(found[1].positional == ["k", "ɒ", "tʃ"])
        #expect(found[0].named["name"] == "Ed")
        #expect(found[2].named["label"] == "locally")
        #expect(found[2].outermost == nil)
        #expect(Wikitext.arguments(of: Array("a|[[b|c]]|{{d|e}}")) == ["a", "[[b|c]]", "{{d|e}}"])
    }

    @Test
    internal func `D-156 bold terms are found with where they end`() {
        let terms = Wikitext.boldTerms(
            in: Array("'''Peabody''' and '''''Hamlet''''' and '''open\n"))
        #expect(terms.map(\.text) == ["Peabody", "Hamlet"])
        #expect(terms.first?.end == 13)
    }

    @Test
    internal func `D-156 wikitext becomes plain text`() {
        #expect(WikipediaText.plain("''[[Ed Koch|Edward]]'' Koch") == "Edward Koch")
        #expect(WikipediaText.plain("Kaua{{okina}}i") == "Kauaʻi")
        #expect(WikipediaText.plain("{{lang|de|Kapellmeister}}") == "Kapellmeister")
        #expect(WikipediaText.plain("{{lang-fr|mille-feuille}}") == "mille-feuille")
        #expect(WikipediaText.plain("Khu{{sfn|Kitchen|2003}}") == "Khu")
        #expect(WikipediaText.plain("A&nbsp;B&amp;C<ref>cite</ref> <small>D</small>") == "A B&C D")
        #expect(WikipediaText.plain("{{lisp2|cons}}") == nil)
        #expect(WikipediaText.plain("{{lang|de|{{unknown}}}}") == nil)
        #expect(WikipediaText.plain("{{open") == nil)
        #expect(WikipediaText.plain("<ref>only</ref>") == nil)
    }

    @Test
    internal func `D-167 the kind comes from table 3.2, then from the title`() throws {
        let kinds: [((lead: String, title: String), EntryKind)] = [
            (("{{Infobox settlement}}", "Peabody, Massachusetts"), .place),
            (("{{Infobox officeholder}}", "Ed Koch"), .person),
            (("{{Infobox football biography}}", "A"), .person),
            (("{{Infobox college coach}}", "A"), .person),
            (("{{Infobox university}}", "A"), .organization),
            (("{{Infobox musical artist|background=group_or_band}}", "MGMT"), .organization),
            (("{{Infobox musical artist|background=solo_singer}}", "A"), .person),
            (("{{Infobox given name}}", "Siobhan"), .name),
            (("{{Infobox name}}", "A"), .name),
            (("{{Infobox_UK_place}}", "A"), .place),
            (("{{Infobox drug}}", "Peabody, Massachusetts"), .topic),
            (("{{Drugbox}}", "A"), .topic),
            (("", "Koch (surname)"), .name),
            (("", "Siobhan (given name)"), .name),
            (("", "Milo (name)"), .name),
            (("", "Cureall, Missouri"), .place),
            (("", "Adam Gifford, Lord Gifford"), .person),
            (("", "Thomas Cholmondeley, 1st Baron Delamere"), .person),
            (("", "Gnocchi"), .topic),
        ]
        for ((lead, title), kind) in kinds {
            #expect(
                WikipediaKind.kind(title: title, templates: Self.templates(lead)) == kind,
                "\(lead) \(title)")
        }
        #expect(
            WikipediaKind.reportName(of: try Self.template("{{Infobox_UK place}}")) == "uk place")
        #expect(WikipediaKind.reportName(of: try Self.template("{{Drugbox}}")) == "drugbox")
        #expect(WikipediaKind.isInfobox("speciesbox"))
        #expect(!WikipediaKind.isInfobox("ipac-en"))
    }

    @Test
    internal func `D-161 IPAc-en labels decide British only and local`() throws {
        let british = WikipediaSounds.read(try Self.template("{{IPAc-en|UK|k|ɑːr}}"))
        #expect(british == .failure(.britishOnly))
        let both = WikipediaSounds.read(try Self.template("{{IPAc-en|uk|us|k|ɑːr}}"))
        #expect((try? both.get())?.isLocal == false)
        let localTemplate = try Self.template("{{IPAc-en|local|audio=x.ogg|ˈ|b|ɔɪ|s|i}}")
        let local = try WikipediaSounds.read(localTemplate).get()
        #expect(local.isLocal)
        #expect(local.variants == [.accentNeutral(["ˈ", "b", "ɔɪ", "s", "i"])])
        let variantsTemplate = try Self.template("{{IPAc-en|ˈ|ɒr|ɪ|ɡ|ən|,_|-|ɡ|ɒ|n}}")
        let variants = try WikipediaSounds.read(variantsTemplate).get()
        #expect(variants.variants.count == 2)
    }

    @Test
    internal func `D-162 IPA templates by language and label`() throws {
        let read = { (text: String) in WikipediaSounds.read(try Self.template(text)) }
        #expect((try? read("{{IPA|en|ˈwɪstə|label=locally}}").get())?.isLocal == true)
        #expect((try? read("{{IPA|en-US|ˈwɪstə}}").get())?.isLocal == false)
        #expect((try? read("{{IPA|en-CA|təˈɹɒnoʊ|local}}").get())?.isLocal == true)
        #expect((try? read("{{IPA|en|təˈɹɒnoʊ|localpron}}").get())?.isLocal == true)
        #expect(try read("{{IPA|en-CA|ˈtɹɒnoʊ|also}}") == .failure(.otherEnglishRegion("en-CA")))
        #expect(try read("{{IPA|it|ˈɲɔkki}}") == .failure(.otherLanguage("it")))
        #expect(try read("{{IPA|es|ˈponse|label=Spanish:}}") == .failure(.otherLanguage("es")))
        #expect(try read("{{IPA|/ˈpibədi/}}") == .failure(.otherLanguage("/ˈpibədi/")))
        #expect(try read("{{IPA|en|ˈx|label=UK:}}") == .failure(.freeTextLabel("UK:")))
        let general = try read("{{IPA|en|ˈwɪstə}}").get()
        #expect(general.variants == [.generalIPA("ˈwɪstə")])
        #expect(
            try general.variants[0].readings(form: .generalAmerican, spelling: "").map(\.text) == [
                "ˈwɪstə"
            ])
    }
}
