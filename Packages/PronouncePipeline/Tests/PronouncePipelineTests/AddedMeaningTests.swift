import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of two entries of one spelling and kind that only their descriptions tell apart, and of
/// those that become one (REQ-ENT-2, REQ-REV-12, D-458).
internal struct AddedMeaningTests {
    /// Each entry as "spelling kind | context | description: sounds", in `sort` order.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The lines.
    private static func lines(_ entries: [Entry]) -> [String] {
        entries.map { entry in
            let told = ["\(entry.spelling) \(entry.kind.code)", entry.context, entry.detail ?? ""]
                .filter { !$0.isEmpty }.joined(separator: " | ")
            return told + (entry.isDetailFromAI ? " (AI)" : "") + ": "
                + entry.pronunciations.map(\.ipa).joined(separator: ", ")
        }
    }

    /// What an answer that adds one meaning makes of an entry, a second reviewer agreeing.
    ///
    /// - Parameters:
    ///   - addition: The meaning, as an answer gives it.
    ///   - entry: The entry.
    /// - Returns: The entries as `lines` gives them.
    /// - Throws: An error for an answer that fails.
    private static func adding(_ addition: String, to entry: Entry) throws -> [String] {
        let answer = try SpellingReviewFixture.accepted(to: [entry]) { _ in
            #""add": [\#(addition)]"#
        }
        return lines(
            SpellingReviewFixture.apply([entry], answers: [answer], agreeing: true).entries)
    }

    /// What a fix of the first entry makes of two entries, a second reviewer agreeing.
    ///
    /// - Parameters:
    ///   - fix: What the fix says, but for the meaning's number.
    ///   - entries: The entries, of two kinds.
    /// - Returns: The entries as `lines` gives them.
    /// - Throws: An error for an answer that fails.
    private static func fixing(_ fix: String, in entries: [Entry]) throws -> [String] {
        let answer = try SpellingReviewFixture.accepted(to: entries) { question in
            let number = try SpellingReviewFixture.number(of: entries[0].kind, in: question)
            return #""fix": [{"m": \#(number), \#(fix)}]"#
        }
        return lines(
            SpellingReviewFixture.apply(entries, answers: [answer], agreeing: true).entries)
    }

    @Test
    internal func `D-458 an added meaning stands beside one of its kind that says otherwise`()
        throws
    {
        let gear = try SpellingReviewFixture.entry(
            "pinion",
            .word,
            [("ˈpɪnjən", ["cmudict"])],
            context: "",
            detail: "Small gear")
        let addition = #"{"kind": "word", "detail": "wing of a bird", "ipa": "ˈpɪnjən"}"#
        #expect(
            try Self.adding(addition, to: gear) == [
                "pinion word | Small gear: ˈpɪnjən",
                "pinion word | wing of a bird (AI): ˈpɪnjən",
            ])
        // The very same meaning is none that is missing.
        let same = #"{"kind": "word", "detail": "Small gear", "ipa": "ˈpɪnjən"}"#
        #expect(try Self.adding(same, to: gear) == ["pinion word | Small gear: ˈpɪnjən"])
    }

    @Test
    internal func `D-458 an added meaning goes into an entry that says nothing`() throws {
        // NEEN is one list's guess at the German word, which the reviewer says as nine.
        let nein = try SpellingReviewFixture.entry("nein", .word, [("nin", ["amepd"])])
        let addition = #"{"kind": "word", "detail": "no, in German", "ipa": "naɪn"}"#
        #expect(
            try Self.adding(addition, to: nein) == ["nein word | no, in German (AI): naɪn, nin"])
        // A sound that the entry has already keeps its sources, first.
        let known = try SpellingReviewFixture.entry(
            "nein", .word, [("nin", ["amepd"]), ("naɪn", ["wiktionary"])])
        #expect(
            try Self.adding(addition, to: known) == ["nein word | no, in German (AI): naɪn, nin"])
        // Another kind, or a sound far from it, is another thing.
        let name = try SpellingReviewFixture.entry("Nein", .name, [("nin", ["amepd"])])
        #expect(
            try Self.adding(addition, to: name) == [
                "Nein name: nin", "nein word | no, in German (AI): naɪn",
            ])
        let cinque = try SpellingReviewFixture.entry("cinque", .word, [("sɪŋk", ["cmudict"])])
        let five = #"{"kind": "word", "detail": "five, in Italian", "ipa": "ˈtʃɪŋkweɪ"}"#
        #expect(
            try Self.adding(five, to: cinque) == [
                "cinque word: sɪŋk", "cinque word | five, in Italian (AI): ˈtʃɪŋkweɪ",
            ])
    }

    @Test
    internal func `D-458 a word that is a place after all joins it`() throws {
        let word = try SpellingReviewFixture.entry(
            "Ossetia", .word, [("ɔˈsɛtiə", ["moby"]), ("ɑˈsiʃə", ["wiktionary"])])
        let place = try SpellingReviewFixture.entry(
            "Ossetia",
            .place,
            [("ɑˈsiʃə", ["wikipedia"])],
            context: "Ossetia",
            detail: "Region in the Caucasus")
        // It stands where the first of the two did, that one's sounds first. The title, which only
        // repeats the spelling, is no other place.
        #expect(
            try Self.fixing(#""kind": "place""#, in: [word, place]) == [
                "Ossetia place | Ossetia | Region in the Caucasus: ɔˈsɛtiə, ɑˈsiʃə"
            ])
        let later = try SpellingReviewFixture.accepted(to: [place, word]) { question in
            let number = try SpellingReviewFixture.number(of: .word, in: question)
            return #""fix": [{"m": \#(number), "kind": "place"}]"#
        }
        let outcome = SpellingReviewFixture.apply(
            [place, word], answers: [later], agreeing: true)
        let joined = try #require(outcome.entries.first)
        #expect(outcome.entries.count == 1 && outcome.counts.impossible == 0)
        // A sound that both have is given by the sources of both, in their order (REQ-MRG-5).
        #expect(
            joined.pronunciations.map { $0.sources.map(\.rawValue) } == [
                ["wikipedia", "wiktionary"], ["moby"],
            ])
        #expect(joined.pronunciations.map(\.label) == [.common, .also])
    }

    @Test
    internal func `D-458 two things stay two, unless their first sound says they are one`()
        throws
    {
        let ohio = try SpellingReviewFixture.entry(
            "Toledo",
            .place,
            [("təˈlidoʊ", ["wikipedia"])],
            context: "",
            detail: "City in Ohio")
        let word = { (ipa: String) in
            try SpellingReviewFixture.entry(
                "Toledo", .word, [(ipa, ["wiktionary"])], context: "", detail: "a city")
        }
        // A new description is of another thing, said the same or not.
        let spain = #""kind": "place", "detail": "City in Spain""#
        for ipa in ["təˈleɪdoʊ", "təˈlidoʊ"] {
            #expect(
                try Self.fixing(spain, in: [try word(ipa), ohio]) == [
                    "Toledo place | City in Spain (AI): \(ipa)",
                    "Toledo place | City in Ohio: təˈlidoʊ",
                ])
        }
        // With descriptions of their own, the first sound decides.
        #expect(
            try Self.fixing(#""kind": "place""#, in: [try word("təˈleɪdoʊ"), ohio]) == [
                "Toledo place | a city: təˈleɪdoʊ", "Toledo place | City in Ohio: təˈlidoʊ",
            ])
        #expect(
            try Self.fixing(#""kind": "place""#, in: [try word("təˈlidoʊ"), ohio]) == [
                "Toledo place | City in Ohio: təˈlidoʊ"
            ])
    }

    @Test
    internal func `D-458 a name says no more than another, so two are always one`() throws {
        let word = try SpellingReviewFixture.entry("Amit", .word, [("ˈɑmɪt", ["moby"])])
        let name = try SpellingReviewFixture.entry(
            "Amit", .name, [("əˈmit", ["cmudict"])], context: "", detail: "given name")
        #expect(
            try Self.fixing(#""kind": "name""#, in: [word, name]) == [
                "Amit name | given name: ˈɑmɪt, əˈmit"
            ])
        // People and series are told apart by their context.
        let person = try SpellingReviewFixture.entry(
            "Doc", .fiction, [("dɑk", ["generated"])], context: "Snow White", detail: nil)
        let other = try SpellingReviewFixture.entry("Doc", .word, [("dɑk", ["cmudict"])])
        #expect(
            try Self.fixing(#""kind": "fiction", "series": "Cars""#, in: [other, person]) == [
                "Doc fiction | Cars: dɑk", "Doc fiction | Snow White: dɑk",
            ])
    }
}
