import FoundationModels
import PronounceKit
import Testing

@testable import PronounceFallback

/// Tests of Apple's on-phone model as an engine (REQ-FB-3), on a stand-in for the model.
internal struct AppleModelEngineTests {
    @Test
    internal func `REQ-FB-3 the model is asked greedily, with the instructions and the query`()
        async throws
    {
        let model = StubAppleModel(answers: [AppleModelAnswer(ipa: "ˈθɹɛnɪk", kind: .word)])
        let reply = await AppleModelEngine(model: model).reply(to: "Thrennick")
        let record = try Record(
            spelling: "Thrennick",
            kind: .word,
            pronunciations: [RecordPronunciation(ipa: "ˈθɹɛnɪk", reviewed: false)]
        )
        #expect(reply == .records([record]))
        #expect(
            model.asks == [
                .init(
                    prompt: "Word or name: Thrennick",
                    instructions: AppleModelPrompt.instructions,
                    sampled: false)
            ])
    }

    @Test(arguments: [
        (EntryKind.word, ""), (.name, ""), (.place, "Leominster, Massachusetts"),
        (.person, "Saoirse Ronan"), (.organization, "NASA"), (.topic, "Apoptosis"),
    ])
    internal func `D-263 the kind keeps its context in the record`(kind: EntryKind, context: String)
        async
    {
        let model = StubAppleModel(answers: [
            AppleModelAnswer(ipa: "ˈlɛmɪnstɚ", kind: kind, context: context)
        ])
        guard case .records(let records) = await AppleModelEngine(model: model).reply(to: "Blorf")
        else {
            Issue.record("no record")
            return
        }
        #expect(records.map(\.kind) == [kind])
        #expect(records.map(\.context) == [context])
    }

    @Test
    internal func `REQ-FB-3 the answer is read as General IPA, a symbol outside it invalid`()
        async
    {
        let model = StubAppleModel(answers: [
            AppleModelAnswer(ipa: "ɡrɑːnt", kind: .word),
            AppleModelAnswer(ipa: "ˈoθərz", kind: .word),
        ])
        let engine = AppleModelEngine(model: model)
        guard case .records(let records) = await engine.reply(to: "grant") else {
            Issue.record("no record")
            return
        }
        #expect(records.first?.pronunciations.map(\.ipa) == ["ɡɹɑnt"])
        #expect(await engine.reply(to: "others", attempt: 1) == .invalid)
    }

    @Test(arguments: [
        (EntryKind.place, "", EntryKind.word, ""),
        (.place, "  Leominster, Massachusetts ", .place, "Leominster, Massachusetts"),
        (.organization, "   ", .word, ""),
        (.person, "Saoirse\nRonan", .name, ""),
        (.topic, "Blo\u{200B}rf", .word, ""),
    ])
    internal func `D-300 a context the record refuses is trimmed, else dropped with its kind`(
        kind: EntryKind, context: String, keptKind: EntryKind, keptContext: String
    ) async {
        let model = StubAppleModel(answers: [
            AppleModelAnswer(ipa: "blɔɹf", kind: kind, context: context)
        ])
        guard case .records(let records) = await AppleModelEngine(model: model).reply(to: "Blorf")
        else {
            Issue.record("no record")
            return
        }
        #expect(records.map(\.kind) == [keptKind])
        #expect(records.map(\.context) == [keptContext])
        #expect(records.first?.pronunciations.map(\.ipa) == ["blɔɹf"])
    }

    @Test
    internal func `D-300 an unreadable pronunciation stays invalid whatever its context`() async {
        let model = StubAppleModel(answers: [AppleModelAnswer(ipa: "ˈoθərz", kind: .place)])
        #expect(await AppleModelEngine(model: model).reply(to: "Blorf") == .invalid)
    }

    @Test
    internal func `REQ-FB-1 an error of the model, such as a refusal, is nothing`() async {
        let model = StubAppleModel(answers: [nil])
        #expect(await AppleModelEngine(model: model).reply(to: "Blorf") == .nothing)
    }

    @Test
    internal func `D-265 an unreadable answer is asked once more, sampled`() async {
        let model = StubAppleModel(answers: [
            AppleModelAnswer(ipa: "ˈɡoʊlden", kind: .word),
            AppleModelAnswer(ipa: "ˈɡoʊldən", kind: .word),
        ])
        let answers = await Fallback(engines: [AppleModelEngine(model: model)]).answers(
            for: "golden")
        #expect(answers.map(\.source) == [AppleModelEngine.code])
        #expect(answers.first?.confidence == 0.10)
        #expect(model.asks.map(\.sampled) == [false, true])
    }

    @Test(arguments: AppleModelAvailability.allCases.filter { $0 != .available })
    internal func `REQ-FB-5 an unavailable model is skipped silently, whatever the reason`(
        reason: AppleModelAvailability
    ) async {
        let model = StubAppleModel(reason, answers: [AppleModelAnswer(ipa: "blɔɹf", kind: .word)])
        let engine = AppleModelEngine(model: model)
        #expect(engine.isAvailable() == false)
        #expect(await Fallback(engines: [engine]).answers(for: "blorf").isEmpty)
        #expect(model.asks.isEmpty)
    }

    @Test
    internal func `REQ-FB-5 the system's reasons, each read as the engine's`() {
        guard #available(iOS 26, macOS 26, *) else {
            return
        }
        typealias System = SystemLanguageModel.Availability
        let reasons: [(System, AppleModelAvailability)] = [
            (.available, .available),
            (.unavailable(.deviceNotEligible), .deviceNotEligible),
            (.unavailable(.appleIntelligenceNotEnabled), .appleIntelligenceOff),
            (.unavailable(.modelNotReady), .modelNotReady),
        ]
        for (system, engine) in reasons {
            #expect(SystemAppleModel.availability(of: system) == engine)
        }
        _ = SystemAppleModel().availability()
    }

    @Test
    internal func `P-FB-6 greedy first, then the 20 likeliest with the seed 42`() {
        guard #available(iOS 26, macOS 26, *) else {
            return
        }
        // R3-23: the sampling of both asks, with P-FB-6's values, not only the cap.
        let greedy = SystemAppleModel.options(sampled: false)
        let sampled = SystemAppleModel.options(sampled: true)
        #expect(greedy.samplingMode == .greedy)
        #expect(sampled.samplingMode == .random(top: 20, seed: 42))
        #expect(
            sampled.samplingMode
                == .random(
                    top: FallbackConstants.appleModelRetryChoices,
                    seed: FallbackConstants.appleModelRetrySeed))
        #expect(greedy.maximumResponseTokens == 200)
        #expect(sampled.maximumResponseTokens == 200)
        #expect(FallbackConstants.appleModelResponseTokens == 200)
    }

    @Test
    internal func `D-263 the guided shape reads as an answer with its context`() {
        guard #available(iOS 26, macOS 26, *) else {
            return
        }
        let shapes: [GuidedKind] = [
            .word, .name, .place(townAndRegion: "A, B"), .person(fullName: "C D"),
            .organization(title: "E"), .topic(title: "F"),
        ]
        let read = shapes.map { GuidedAnswer(ipa: "blɔɹf", kind: $0).answer }
        #expect(read.map(\.kind) == [.word, .name, .place, .person, .organization, .topic])
        #expect(read.map(\.context) == ["", "", "A, B", "C D", "E", "F"])
        #expect(read.allSatisfy { $0.ipa == "blɔɹf" })
    }

    @Test
    internal func `REQ-FB-11 a warm-up hands the model its instructions and the prompt's opening`()
    {
        let model = StubAppleModel(answers: [])
        AppleModelEngine(model: model).prewarm()
        #expect(model.prewarms == [[AppleModelPrompt.instructions, "Word or name: "]])
        #expect(AppleModelPrompt.prompt(for: "Blorf") == "Word or name: Blorf")
        #expect(model.asks.isEmpty)
    }

    @Test
    internal func `REQ-FB-11 an unavailable model is not warmed up`() {
        let model = StubAppleModel(.appleIntelligenceOff, answers: [])
        AppleModelEngine(model: model).prewarm()
        #expect(model.prewarms.isEmpty)
    }

    @Test
    internal func `P-FB-2 Apple's model has 10 seconds, the retry included`() {
        #expect(AppleModelEngine(model: StubAppleModel(answers: [])).timeLimit == .seconds(10))
    }
}
