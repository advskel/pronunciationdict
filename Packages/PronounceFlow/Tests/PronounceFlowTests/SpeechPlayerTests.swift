import AVFAudio
import Foundation
import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the speech player, with a stand-in voice (`06` §6, D-340).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SpeechPlayerTests {
    /// Settings of a test's own, empty at first.
    ///
    /// - Returns: The settings.
    /// - Throws: An issue when there are none.
    private static func settings() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "speech-\(UUID().uuidString)"))
    }

    /// A player with settings of its own.
    ///
    /// - Parameter voice: The voice.
    /// - Returns: The player.
    /// - Throws: An issue when there are no settings.
    private static func player(_ voice: StandInVoice) throws -> SpeechPlayer {
        SpeechPlayer(voice: voice, settings: try settings())
    }

    @Test
    internal func `REQ-UI-33 the voice speaks at the chosen speed, which is kept (D-528)`() throws {
        let voice = StandInVoice(hasAmericanVoice: true)
        let settings = try Self.settings()
        let player = SpeechPlayer(voice: voice, settings: settings)
        let ipa = try AmericanIPA("ˈpibədi")
        player.speak(ipa, spelling: "Peabody")
        player.speed = .slowest
        player.speak(ipa, spelling: "Peabody")
        #expect(voice.speeds == [.normal, .slowest])
        #expect(SpeechPlayer(voice: voice, settings: settings).speed == .slowest)
        // A value that no version of the app knows is the normal speed.
        settings.set("warp", forKey: FlowConstants.speechSpeedSetting)
        #expect(SpeechPlayer(voice: voice, settings: settings).speed == .normal)
    }

    @Test
    internal func `P-UI-6 the normal speed is the system's own, and each is faster than the last`()
    {
        #expect(SpeechSpeed.choices.map(\.rate) == [0.25, 0.38, 0.5, 0.55])
        #expect(SpeechSpeed.normal.rate == AVSpeechUtteranceDefaultSpeechRate)
    }

    @Test
    internal func `REQ-UI-28 the voice is given the spelling with each word's speech form`()
        throws
    {
        let voice = StandInVoice(hasAmericanVoice: true)
        let player = try Self.player(voice)
        player.speak(try AmericanIPA("ˌbætən ˈɹuʒ"), spelling: "Baton Rouge")
        #expect(voice.spoken.map(\.spelling) == ["Baton Rouge"])
        #expect(voice.spoken.first?.pairs == ["Baton=ˌbæ.tən", "Rouge=ˈɹuʒ"])
    }

    @Test
    internal func `REQ-UI-29 a tap stops the word being said and starts the tapped one`() throws {
        let voice = StandInVoice(hasAmericanVoice: true)
        let player = try Self.player(voice)
        let peabody = try AmericanIPA("ˈpibədi")
        player.speak(peabody, spelling: "Peabody")
        player.speak(peabody, spelling: "Peabody")
        player.speak(try AmericanIPA("kɑtʃ"), spelling: "Koch")
        #expect(
            voice.log == [
                "stop", "speak Peabody=ˈpi.bə.di", "stop", "speak Peabody=ˈpi.bə.di", "stop",
                "speak Koch=kɑt\u{361}ʃ",
            ])
    }

    @Test
    internal func `REQ-UI-28 no US English voice means no Listen button and no speech`() throws {
        let voice = StandInVoice(hasAmericanVoice: false)
        let player = try Self.player(voice)
        let ipa = try AmericanIPA("ˈpibədi")
        #expect(!player.canSpeak(ipa))
        player.speak(ipa, spelling: "Peabody")
        #expect(voice.log.isEmpty)
    }

    @Test
    internal func `REQ-UI-22 only an American pronunciation has a Listen button`() throws {
        let player = try Self.player(StandInVoice(hasAmericanVoice: true))
        #expect(player.canSpeak(try AmericanIPA("ˈpibədi")))
        #expect(!player.canSpeak(nil))
    }

    @Test
    internal func `REQ-SPK-2 an empty spelling says nothing`() throws {
        let voice = StandInVoice(hasAmericanVoice: true)
        try Self.player(voice).speak(try AmericanIPA("ˈpibədi"), spelling: "")
        #expect(voice.log.isEmpty)
    }

    @Test
    internal func `REQ-UITEST-6 tap Listen on a card and the voice is given its speech form`()
        async throws
    {
        let model = SearchModel(clock: FlowClock(ManualClock())) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        model.query = "Peabody"
        await model.submit()
        guard case .cards(let cards, _) = model.content else {
            Issue.record("no cards: \(model.content)")
            return
        }
        let place = try #require(cards.first { $0.kinds == [.place] })
        #expect(place.hasSources)
        let pronunciation = try #require(place.pronunciations.first)
        let voice = StandInVoice(hasAmericanVoice: true)
        let player = try Self.player(voice)
        let ipa = try #require(pronunciation.americanIPA)
        #expect(player.canSpeak(pronunciation.americanIPA))
        player.speak(ipa, spelling: place.spelling)
        #expect(voice.spoken.first?.pairs == ["Peabody=ˈpi.bə.di"])
    }
}
