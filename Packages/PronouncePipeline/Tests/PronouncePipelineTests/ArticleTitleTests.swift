import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of whether an article's title names what a corrected description tells of (REQ-REV-12,
/// D-455).
internal struct ArticleTitleTests {
    @Test
    internal func `REQ-REV-12 a title that names the thing stays`() {
        let kept = [
            ("Galatea (mythological statue)", "Galatea", "Statue carved by Pygmalion"),
            ("Chatham, New Brunswick", "Chatham", "Community in New Brunswick, Canada"),
            ("560 Delila", "Delila", "Main-belt asteroid"),
            ("Daniel Deronda", "Deronda", "Daniel Deronda, novel by George Eliot"),
            ("The Great Hural", "Hural", "Parliament of Mongolia"),
            ("Radio Shabelle", "Shabelle", "Radio station in Somalia"),
            ("Robben Island", "Robben", "Island near Cape Town, South Africa"),
            ("Siachen Glacier", "Siachen", "Glacier in the Karakoram, in Kashmir"),
            ("Oswestry Cricket Club", "Oswestry", "Cricket club in Shropshire, England"),
            ("Piro people (New Mexico)", "Piro", "Native American people of New Mexico"),
            ("The Vandellas", "Vandellas", "Motown vocal group led by Martha Reeves"),
        ]
        for (title, spelling, detail) in kept {
            #expect(ArticleTitle.isOf(title, spelling: spelling, told: detail), "\(title)")
        }
    }

    @Test
    internal func `REQ-REV-12 a title of something else does not`() {
        let left = [
            ("Danny Yamashiro", "Keauhou", "Place on the island of Hawaii"),
            ("Copper River (Alaska)", "Ahtna", "Alaska Native people of the Copper River"),
            ("Battle of Sluys", "Sluys", "Town in the Netherlands, site of a 1340 naval battle"),
            ("Wrath of Rakshasa", "Rakshasa", "Demon in Hindu mythology"),
            ("Leicester Square tube station", "Leicester Square", "Public square in the West End"),
            ("Shuswap Country", "Shuswap", "Region in British Columbia, Canada"),
            ("Streedagh Armada wrecksite", "Streedagh", "Beach in County Sligo, Ireland"),
            ("Colic", "cholic", "Relating to bile, as in cholic acid"),
            ("Ultra vires", "intra vires", "Legal concept meaning within one's powers"),
            ("Polydorus", "Polydoros", "Several figures in Greek mythology"),
        ]
        for (title, spelling, detail) in left {
            #expect(!ArticleTitle.isOf(title, spelling: spelling, told: detail), "\(title)")
        }
    }

    @Test
    internal func `REQ-REV-12 a corrected description drops the title of another thing`() throws {
        let place = try SpellingReviewFixture.entry(
            "Keauhou",
            .person,
            [("keɪˈaʊhoʊ", ["wikipedia"])],
            context: "Danny Yamashiro",
            detail: "American chaplain")
        var fix = ReviewFix(of: 1)
        fix.kind = "place"
        fix.detail = "Place on the island of Hawaii"
        let fixed = try place.with(fix, spelled: "Keauhou")
        #expect(fixed.context.isEmpty && fixed.detail == fix.detail && fixed.isDetailFromAI)
        // Another kind alone says nothing against the title, nor does another series.
        fix.detail = nil
        #expect(try place.with(fix, spelled: "Keauhou").context == "Danny Yamashiro")
        let character = try SpellingReviewFixture.entry(
            "Doc", .fiction, [("dɑk", ["generated"])], context: "Snow White", detail: nil)
        fix.kind = nil
        fix.detail = "One of the seven dwarfs"
        #expect(try character.with(fix, spelled: "Doc").context == "Snow White")
    }

    @Test
    internal func `REQ-REV-12 what is no name any longer is no surname`() throws {
        let name = try SpellingReviewFixture.entry(
            "Marfa", .name, [("ˈmɑɹfə", ["cmudict"])], context: "", detail: "surname")
        var fix = ReviewFix(of: 1)
        fix.kind = "place"
        #expect(try name.with(fix, spelled: "Marfa").detail == nil)
        fix.detail = "City in Texas"
        #expect(try name.with(fix, spelled: "Marfa").detail == "City in Texas")
        // Any other description stays until a fix gives another.
        let place = try SpellingReviewFixture.entry(
            "Marfa", .place, [("ˈmɑɹfə", ["cmudict"])], context: "", detail: "City in Texas")
        fix.kind = "brand"
        fix.detail = nil
        #expect(try place.with(fix, spelled: "Marfa").detail == "City in Texas")
    }
}
