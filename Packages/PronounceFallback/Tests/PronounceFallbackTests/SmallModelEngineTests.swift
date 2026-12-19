import PronounceKit
import Synchronization
import Testing

@testable import PronounceFallback

/// Tests of the small model's engine (REQ-FB-2), on a stand-in model: no test runs the real one.
internal struct SmallModelEngineTests {
    /// The stand-in's answers.
    private static let answers = [
        "blorf": "blˈɔɹf", "dad": "dˌæd", "gruhn": "ɡɹˌʌn", "o'brien": "ˈObɹiən", "j": "ʤˈA",
        "la": "lɑ", "druck": "dɹˈˌʌk", "le": "l", "yakky": "jæki", "daggy": "dˌæɡi",
    ]

    /// An engine on a stand-in model.
    ///
    /// - Parameter answers: The stand-in's answers.
    /// - Returns: The engine and the log of the words its model was given.
    private static func engine(_ answers: [String: String] = Self.answers)
        -> (SmallModelEngine, WordLog)
    {
        let log = WordLog()
        return (SmallModelEngine { StubPredictor(answers, log: log) }, log)
    }

    /// The IPA of a reply's one record.
    ///
    /// - Parameter reply: The reply.
    /// - Returns: Its IPA, or nil when it is not one record.
    private static func ipa(_ reply: EngineReply) -> String? {
        guard case .records(let records) = reply, records.count == 1 else {
            return nil
        }
        return records[0].pronunciations.first?.ipa
    }

    @Test
    internal func `REQ-FB-2 each word is lowercased and predicted on its own`() async {
        let (engine, words) = Self.engine()
        let reply = await engine.reply(to: "  BLORF Druck ")
        #expect(Self.ipa(reply) == "ˈblɔɹf ˈdɹʌk")
        #expect(words.all == ["blorf", "druck"])
        guard case .records(let records) = reply else {
            Issue.record("no records")
            return
        }
        #expect(records[0].spelling == "BLORF Druck")
        #expect(records[0].kind == .word)
        #expect(records[0].pronunciations[0].reviewed == false)
    }

    @Test
    internal func `D-260 apostrophes are given as one, periods dropped`() async {
        let (engine, words) = Self.engine()
        #expect(Self.ipa(await engine.reply(to: "O’Brien")) == "ˈoʊbɹiən")
        #expect(Self.ipa(await engine.reply(to: "J. Blorf")) == "ˈdʒeɪ ˈblɔɹf")
        #expect(words.all == ["o'brien", "j", "blorf"])
    }

    @Test(arguments: ["café", "Zoë", "Nuñez", "R2D2", "blorf 2", "Łódź", "..."])
    internal func `D-260 any other character means no answer, without asking the model`(
        _ query: String
    ) async {
        let (engine, words) = Self.engine()
        #expect(await engine.reply(to: query) == .nothing)
        #expect(words.all.isEmpty)
    }

    @Test(arguments: [
        "rock & roll", "Tom + Jerry", "R & B", "AT&T", "blorf!", "blorf (druck)", "blorf 🙂",
        "blorf * druck",
    ])
    internal func `D-279 a symbol, even standing alone, means no answer`(_ query: String) async {
        let (engine, words) = Self.engine()
        #expect(await engine.reply(to: query) == .nothing)
        #expect(words.all.isEmpty)
    }

    @Test
    internal func `D-279 every separator of REQ-KEY-5 parts the words it reads`() async {
        let (engine, words) = Self.engine()
        // A space, a hyphen, a dash of P-KEY-5, a comma, and a slash part words.
        for query in ["blorf druck", "blorf-druck", "blorf\u{2013}druck", "blorf, druck"] {
            #expect(Self.ipa(await engine.reply(to: query)) == "ˈblɔɹf ˈdɹʌk")
        }
        #expect(Self.ipa(await engine.reply(to: "blorf/druck")) == "ˈblɔɹf ˈdɹʌk")
        #expect(words.all.count == 10)
    }

    @Test
    internal func `D-261 a one-syllable word of several takes the primary stress`() async {
        let (engine, _) = Self.engine()
        #expect(Self.ipa(await engine.reply(to: "Dad Gruhn")) == "ˈdæd ˈɡɹʌn")
        #expect(Self.ipa(await engine.reply(to: "la la")) == "ˈlɑ ˈlɑ")
        #expect(Self.ipa(await engine.reply(to: "dad")) == "dæd")
    }

    @Test
    internal func `D-299 a one-word answer with only a secondary stress takes the primary`() async {
        let (engine, _) = Self.engine()
        #expect(Self.ipa(await engine.reply(to: "daggy")) == "ˈdæɡi")
        #expect(Self.ipa(await engine.reply(to: "daggy dad")) == "ˌdæɡi ˈdæd")
    }

    @Test
    internal func `REQ-FB-9 an answer that cannot be read is invalid`() async {
        let (engine, _) = Self.engine()
        #expect(await engine.reply(to: "le") == .invalid)
        #expect(await engine.reply(to: "yakky") == .invalid)
    }

    @Test
    internal func `REQ-FB-1 a word the model gives nothing for means nothing`() async {
        let (engine, _) = Self.engine()
        #expect(await engine.reply(to: "blorf zzyzx") == .nothing)
    }

    @Test
    internal func `REQ-FB-5 a model that does not load is unavailable, and tried again`() async {
        let loads = Mutex(0)
        let engine = SmallModelEngine {
            let count = loads.withLock { count in
                count += 1
                return count
            }
            return count > 1 ? StubPredictor(Self.answers, log: WordLog()) : nil
        }
        #expect(await engine.isAvailable() == false)
        #expect(await engine.isAvailable())
        #expect(Self.ipa(await engine.reply(to: "blorf")) == "blɔɹf")
        #expect(loads.withLock { $0 } == 2)
    }

    @Test
    internal func `REQ-FB-1 an engine whose model does not load gives nothing`() async {
        let engine = SmallModelEngine { nil }
        #expect(await engine.reply(to: "blorf") == .nothing)
    }

    @Test
    internal func `REQ-FB-2 the engine names the small model and P-CONF-8's confidence`() {
        let (engine, _) = Self.engine()
        #expect(engine.source == FallbackConstants.smallModelSource)
        #expect(engine.confidence == FallbackConstants.smallModelConfidence)
    }

    @Test
    internal func `REQ-FB-9 the small model is not asked again, and has no time limit`() async {
        let (engine, words) = Self.engine()
        #expect(Self.ipa(await engine.reply(to: "blorf", attempt: 0)) == "blɔɹf")
        #expect(await engine.reply(to: "blorf", attempt: 1) == .nothing)
        #expect(words.all == ["blorf"])
        #expect(engine.timeLimit == nil)
    }
}
