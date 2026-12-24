import PronounceKit
import PronounceStore
import Testing

@testable import PronouncePipeline

/// Tests of the spellings of one merge key that stay entries apart: a word in capitals only
/// (D-189, D-207) and an accented spelling (D-227).
internal struct SpellingsApartTests {
    /// The `word` entries of a result, each as its spelling and its pronunciations.
    ///
    /// - Parameter result: The merge's result.
    /// - Returns: One line for each `word` entry, in `sort` order.
    private static func words(_ result: MergeResult) -> [String] {
        result.entries.map(\.entry).filter { $0.kind == .word }.map { entry in
            "\(entry.spelling): \(entry.pronunciations.map(\.ipa).joined(separator: " "))"
        }
    }

    @Test
    internal func `D-189 a capitals-only word joins the small-letter word only by a shared sound`()
        throws
    {
        // Misaki gold's SOB is the word sob; Wiktionary's is the initialism.
        let records = [
            try MergeFixture.word("misaki_gold", "sob", ["sɑb"]),
            try MergeFixture.word("misaki_gold", "SOB", ["sɑb"]),
            try MergeFixture.word("wiktionary", "SOB", ["ˌɛsoʊˈbi"]),
            try MergeFixture.word("wiktionary", "sob", ["sɑb"]),
        ]
        let result = try MergeFixture.merge(records)
        #expect(Self.words(result) == ["sob: sɑb", "SOB: ˌɛs oʊ ˈbi"])
        #expect(result.capitalsApart == 1 && result.accentsApart == 0)
        let sob = try #require(MergeFixture.entry(result, "sob", .word))
        #expect(sob.pronunciations[0].sources.map(\.rawValue) == ["misaki_gold", "wiktionary"])
        // Search still finds both by one key.
        #expect(result.entries.map(\.keys) == [["sob"], ["sob"]])
        #expect(result.searchKeys.map(\.display) == ["sob"])
        // With a shared sound, the capitals join as before (D-146).
        let joined = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "sob", ["sɑb"]),
            try MergeFixture.word("wiktionary", "SOB", ["sɑb", "ˌɛsoʊˈbi"]),
        ])
        #expect(Self.words(joined) == ["sob: sɑb ˌɛs oʊ ˈbi"])
        #expect(joined.capitalsApart == 0)
    }

    @Test
    internal func `D-189 the records in capitals that do not join share one entry`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "cites", ["saɪts"]),
            try MergeFixture.word("wiktionary", "CITES", ["ˈsaɪtiz"]),
            try MergeFixture.word("moby", "CITES", ["ˈsaɪtiz", "ˈsitɛs"]),
        ])
        #expect(Self.words(result) == ["cites: saɪts", "CITES: ˈsaɪtiz ˈsitɛs"])
        let treaty = try #require(MergeFixture.entry(result, "CITES", .word))
        #expect(treaty.pronunciations[0].sources.map(\.rawValue) == ["wiktionary", "moby"])
        #expect(result.capitalsApart == 1)
    }

    @Test
    internal func `D-189 a source without capitals joins each entry that has an equal sound`()
        throws
    {
        let records = [
            try MergeFixture.word("misaki_gold", "sob", ["sɑb"]),
            try MergeFixture.word("wiktionary", "SOB", ["ˌɛsoʊˈbi"]),
            // CMUdict writes no capitals: its three pronunciations are of both words.
            try MergeFixture.word("cmudict", "sob", ["sɑb", "ˌɛsoʊˈbi", "sɔb"]),
        ]
        let result = try MergeFixture.merge(records)
        // The one neither entry has joins the small-letter word.
        #expect(Self.words(result) == ["sob: sɑb sɔb", "SOB: ˌɛs oʊ ˈbi"])
        let initialism = try #require(MergeFixture.entry(result, "SOB", .word))
        #expect(initialism.pronunciations[0].sources.map(\.rawValue) == ["wiktionary", "cmudict"])
        // Nothing is set apart by a source without capitals alone: us keeps both sounds.
        let pronoun = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "us", ["ʌs"]),
            try MergeFixture.word("cmudict", "us", ["ʌs", "ˌjuˈɛs"]),
        ])
        #expect(Self.words(pronoun) == ["us: ʌs ˌju ˈɛs"])
    }

    @Test
    internal func `D-207 a capitals-only record stands apart only from a small-letter entry`()
        throws
    {
        // Misaki gold, the best case-aware source, writes AWOL, so the entry is spelled AWOL
        // (REQ-MRG-8): Wiktionary's AWOL said as letters stays in it, a second sound.
        let awol = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "AWOL", ["ˈeɪˌwɔl"]),
            try MergeFixture.word("wiktionary", "awol", ["ˈeɪˌwɔl"]),
            try MergeFixture.word("wiktionary", "AWOL", ["ˌeɪˌdʌbəljuˌoʊˈɛl"]),
        ])
        #expect(Self.words(awol) == ["AWOL: ˈeɪˌwɔl ˌeɪ ˌdʌbəlju ˌoʊ ˈɛl"])
        #expect(awol.capitalsApart == 0)
        // A capitalized spelling is not in capitals only (Mobile and mobile), and neither is
        // one letter (I).
        let mobile = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "mobile", ["ˈmoʊbəl"]),
            try MergeFixture.word("wiktionary", "Mobile", ["moʊˈbil"]),
            try MergeFixture.word("wiktionary", "i", ["i"]),
            try MergeFixture.word("wiktionary", "I", ["aɪ"]),
        ])
        #expect(Self.words(mobile) == ["I: aɪ i", "mobile: moʊˈbil ˈmoʊbəl"])
    }

    @Test
    internal func `D-207 only American pronunciations are compared, and a side with none joins`()
        throws
    {
        // The small-letter rsvp has only its French original: nothing to compare with.
        let rsvp = try MergeFixture.merge([
            try MergeFixture.word("misaki_gold", "RSVP", ["ˌɑˌɹɛsˌviˈpi"]),
            try MergeFixture.borrowed("wiktionary", "rsvp", .word, [], original: ("fr", "ɛʁ.ɛs")),
            try MergeFixture.word("wiktionary", "RSVP", ["ˌɑˌɹɛsˌviˈpi"]),
        ])
        #expect(Self.words(rsvp) == ["RSVP: ˌɑɹ ˌɛs ˌvi ˈpi ɛʁ.ɛs"])
        // The capitals have only an original: they join, and it stays with the word (D-150).
        let nasa = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "nasa", ["ˈnæsə"]),
            try MergeFixture.borrowed("wiktionary", "NASA", .word, [], original: ("es", "ˈnasa")),
        ])
        #expect(Self.words(nasa) == ["nasa: ˈnæsə ˈnasa"])
        #expect(rsvp.capitalsApart == 0 && nasa.capitalsApart == 0)
        #expect(nasa.originalsLeftOut == 0)
    }

    @Test
    internal func `REQ-PIPE-2 capitals and accents set apart come out the same in any order`()
        throws
    {
        let records = [
            try MergeFixture.word("misaki_gold", "sob", ["sɑb"]),
            try MergeFixture.word("misaki_gold", "SOB", ["sɑb"]),
            try MergeFixture.word("wiktionary", "SOB", ["ˌɛsoʊˈbi"]),
            try MergeFixture.word("cmudict", "sob", ["sɑb", "ˌɛsoʊˈbi", "sɔb"]),
            try MergeFixture.word("moby", "S.O.B.", ["ˌɛˌsoʊˈbi"]),
            try MergeFixture.word("wiktionary", "divorce", ["dɪˈvɔɹs"]),
            try MergeFixture.word("wiktionary", "divorcé", ["dɪˌvɔɹˈseɪ"]),
            try MergeFixture.word("moby", "divorcé", ["dɪˌvɔɹˈsi"]),
            try MergeFixture.word("cmudict", "divorce", ["dɪˈvɔɹs", "dɪˌvɔɹˈseɪ"]),
        ]
        let result = try MergeFixture.merge(records)
        #expect(result.capitalsApart == 1 && result.accentsApart == 1)
        #expect(try MergeFixture.merge(records.reversed()) == result)
        for shift in 1..<records.count {
            let turned = Array(records[shift...] + records[..<shift])
            #expect(try MergeFixture.merge(turned) == result)
        }
    }

    @Test
    internal func `D-227 an accented spelling stays apart when no American sound is shared`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "divorce", ["dɪˈvɔɹs"]),
            try MergeFixture.word("wiktionary", "divorcé", ["dɪˌvɔɹˈseɪ"]),
            try MergeFixture.word("moby", "divorcé", ["dɪˌvɔɹˈsi"]),
            // CMUdict has no accents: each pronunciation joins the entry with an equal one.
            try MergeFixture.word("cmudict", "divorce", ["dɪˈvɔɹs", "dɪˌvɔɹˈseɪ"]),
        ])
        #expect(Self.words(result) == ["divorce: dɪˈvɔɹs", "divorcé: dɪˌvɔɹˈseɪ dɪˌvɔɹˈsi"])
        #expect(result.accentsApart == 1 && result.capitalsApart == 0)
        let man = try #require(MergeFixture.entry(result, "divorcé", .word))
        #expect(man.pronunciations[0].sources.map(\.rawValue) == ["wiktionary", "cmudict"])
        // Search still finds both: the accented one has the plain one's key (REQ-KEY-1).
        #expect(result.entries.map(\.keys) == [["divorce"], ["divorce"]])
        #expect(result.searchKeys.map(\.display) == ["divorce"])
    }

    @Test
    internal func `D-227 an accented spelling that shares a sound, or has no plain one, joins`()
        throws
    {
        let result = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "cafe", ["kæˈfeɪ"]),
            try MergeFixture.word("moby", "café", ["kæˈfeɪ", "kəˈfeɪ"]),
            // No plain spelling to stand apart from.
            try MergeFixture.word("wiktionary", "öre", ["ˈɝə"]),
            try MergeFixture.word("moby", "øre", ["ˈɔɹə"]),
            // A side without an American pronunciation is not tested.
            try MergeFixture.borrowed("wiktionary", "saké", .word, [], original: ("ja", "sake")),
            try MergeFixture.word("moby", "sake", ["seɪk"]),
        ])
        #expect(
            Self.words(result) == ["cafe: kæˈfeɪ kəˈfeɪ", "saké: seɪk sake", "öre: ˈɝə ˈɔɹə"])
        #expect(result.accentsApart == 0)
    }

    @Test
    internal func `D-227 each accented spelling is tested on its own, and names are too`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.word("wiktionary", "ore", ["ɔɹ"]),
            try MergeFixture.word("wiktionary", "öre", ["ˈɝə"]),
            try MergeFixture.word("wiktionary", "øre", ["ˈɔɹə"]),
            try MergeFixture.name("wikipedia", "Jesus", ["ˈdʒizəs"]),
            try MergeFixture.name("wikipedia", "Jesús", ["heɪˈsus"]),
        ])
        #expect(Self.words(result) == ["ore: ɔɹ", "öre: ˈɝə", "øre: ˈɔɹə"])
        #expect(
            MergeFixture.entry(result, "Jesus", .name)?.pronunciations.map(\.ipa) == ["ˈdʒizəs"])
        #expect(
            MergeFixture.entry(result, "Jesús", .name)?.pronunciations.map(\.ipa) == ["heɪˈsus"])
        #expect(result.accentsApart == 3)
    }

    @Test
    internal func `D-227 an entry with a context is one thing, however it is spelled`() throws {
        // A name of one word, so that REQ-MRG-12 makes no entry for a word of it.
        let context = "Espanola, New Mexico"
        let result = try MergeFixture.merge([
            try MergeFixture.specific(
                "wikipedia", "Espanola", .place, ["ˌɛspəˈnoʊlə"], context: context),
            try MergeFixture.specific(
                "voa", "Española", .place, ["ˌɛspənˈjoʊlə"], context: context),
        ])
        #expect(result.entries.count == 1)
        #expect(result.entries.first?.entry.pronunciations.count == 2)
        #expect(result.accentsApart == 0)
    }

    @Test
    internal func `REQ-ENT-2 no two entries share a kind, a spelling, and a context`() throws {
        let entry = { (spelling: String, kind: EntryKind, context: String) in
            try #require(
                try MergeFixture.merge([
                    try MergeFixture.specific(
                        "wikipedia", spelling, kind, ["ˈpibədi"], context: context)
                ])
                .entries.first?.entry)
        }
        let word = try entry("peabody", .word, "")
        let kansas = try entry("Peabody", .place, "Peabody, Kansas")
        let other = try entry("Peabody", .place, "Peabody, Massachusetts")
        #expect(throws: Never.self) {
            try Merger.checkDistinct([word, kansas, other], isReviewed: false)
        }
        #expect(throws: Never.self) { try Merger.checkDistinct([], isReviewed: false) }
        // D-207: the merge fails rather than write two entries that are one to a reader.
        #expect {
            try Merger.checkDistinct([word, kansas, kansas, other], isReviewed: false)
        } throws: { error in
            guard case PipelineError.mergeFailed("Peabody", let reason) = error else {
                return false
            }
            return reason.contains("two place entries") && reason.contains("Peabody, Kansas")
        }
        #expect(throws: PipelineError.self) {
            try Merger.checkDistinct([word, word], isReviewed: false)
        }
    }

    @Test
    internal func `D-458 only the review makes two things of a kind that their words tell apart`()
        throws
    {
        let gear = try SpellingReviewFixture.entry(
            "pinion", .word, [("ˈpɪnjən", ["cmudict"])], context: "", detail: "Small gear")
        let wing = try SpellingReviewFixture.entry(
            "pinion", .word, [("ˈpɪnjən", ["cmudict"])], context: "", detail: "Wing of a bird")
        #expect(throws: Never.self) {
            try Merger.checkDistinct([gear, wing], isReviewed: true)
        }
        #expect(throws: PipelineError.self) {
            try Merger.checkDistinct([gear, gear], isReviewed: true)
        }
        // The merge itself makes one entry of a kind (D-207).
        #expect(throws: PipelineError.self) {
            try Merger.checkDistinct([gear, wing], isReviewed: false)
        }
    }
}
