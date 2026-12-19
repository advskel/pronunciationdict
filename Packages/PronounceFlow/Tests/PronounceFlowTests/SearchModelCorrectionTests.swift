import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the corrections, "Did you mean", and built cards the screen shows (REQ-UI-15,
/// REQ-FLOW-6, D-249), below the screen (D-59).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SearchModelCorrectionTests {
    /// A model on the fixture dictionary, started, with its key list loaded.
    ///
    /// - Returns: The model.
    private static func started() async -> SearchModel {
        let keyList = KeyListLoader()
        let model = SearchModel(keyList: keyList, clock: FlowClock(ManualClock())) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        return model
    }

    /// The spellings of the cards a model shows; none when it shows no cards.
    ///
    /// - Parameter model: The model.
    /// - Returns: The spellings.
    private static func spellings(_ model: SearchModel) -> [String] {
        guard case .cards(let cards, _) = model.content else {
            return []
        }
        return cards.map(\.spelling)
    }

    @Test
    internal func `REQ-UITEST-2 submit a word with one typo and see the correction line`()
        async
    {
        let model = await Self.started()
        model.query = "worcseter"
        await model.submit()
        guard case .corrected(let correction, let cards) = model.content else {
            Issue.record("not corrected: \(model.content)")
            return
        }
        #expect(correction == SearchCorrection(shown: "Worcester", typed: "worcseter"))
        #expect(cards.first?.spelling == "Worcester")
        // D-249: the field keeps the query as typed.
        #expect(model.query == "worcseter")
    }

    @Test
    internal func `REQ-FLOW-6 Search instead looks up the query as typed without correcting`()
        async
    {
        let model = await Self.started()
        model.query = "worcseter"
        await model.submit()
        await model.searchInstead()
        #expect(model.content == .nothingFound(didYouMean: []))
        #expect(model.query == "worcseter")
        // Without a correction on screen, it does nothing.
        await model.searchInstead()
        #expect(model.content == .nothingFound(didYouMean: []))
    }

    @Test
    internal func `D-285 after Search instead, the entry turned down is not offered again`()
        async
    {
        let model = await Self.started()
        model.query = "peabdoy, massachusetts"
        await model.submit()
        guard case .corrected(let correction, let cards) = model.content else {
            Issue.record("not corrected: \(model.content)")
            return
        }
        // R3-13: the query as typed, with only the corrected word replaced.
        #expect(correction.shown == "Peabody, massachusetts")
        #expect(cards.map(\.context) == ["Peabody, Massachusetts"])
        await model.searchInstead()
        // O-171: the correction's text is no key's display text, but its entry's context is:
        // "Peabody, Massachusetts" is one edit from the query, and was just turned down.
        #expect(model.content == .nothingFound(didYouMean: []))
        #expect(model.query == "peabdoy, massachusetts")
    }

    @Test
    internal func `D-249 a Did you mean word is looked up as a tapped suggestion is`() async {
        let model = await Self.started()
        model.query = "porcester"
        await model.submit()
        #expect(model.content == .nothingFound(didYouMean: ["Worcester"]))
        await model.submit(didYouMean: "Worcester")
        #expect(model.query == "Worcester")
        #expect(Self.spellings(model) == ["Worcester"])
    }

    @Test
    internal func `REQ-UI-15 a built card names what it was built from`() async {
        let model = await Self.started()
        model.query = "peabodys"
        await model.submit()
        guard case .cards(let cards, let words) = model.content else {
            Issue.record("no cards: \(model.content)")
            return
        }
        #expect(words.isEmpty)
        #expect(cards.first?.builtFrom == ["Peabody"])
        #expect(cards.first?.pronunciations.first?.label == .derived)
    }
}
