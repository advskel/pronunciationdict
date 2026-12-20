import PronounceKit
import Testing

@testable import PronounceFlow

/// Tests of the speech player, with a stand-in voice (`06` §6, D-340).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct SpeechPlayerTests {
    @Test
    internal func `REQ-UI-28 the voice is given the spelling with each word's speech form`()
        throws
    {
        let voice = StandInVoice(hasAmericanVoice: true)
        let player = SpeechPlayer(voice: voice)
        player.speak(try AmericanIPA("ˌbætən ˈɹuʒ"), spelling: "Baton Rouge")
        #expect(voice.spoken.map(\.spelling) == ["Baton Rouge"])
        #expect(voice.spoken.first?.pairs == ["Baton=ˌbæ.tən", "Rouge=ˈɹuʒ"])
    }

    @Test
    internal func `REQ-UI-29 a tap stops the word being said and starts the tapped one`() throws {
        let voice = StandInVoice(hasAmericanVoice: true)
        let player = SpeechPlayer(voice: voice)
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
        let player = SpeechPlayer(voice: voice)
        let ipa = try AmericanIPA("ˈpibədi")
        #expect(!player.canSpeak(ipa))
        player.speak(ipa, spelling: "Peabody")
        #expect(voice.log.isEmpty)
    }

    @Test
    internal func `REQ-UI-22 only an American pronunciation has a Listen button`() throws {
        let player = SpeechPlayer(voice: StandInVoice(hasAmericanVoice: true))
        #expect(player.canSpeak(try AmericanIPA("ˈpibədi")))
        #expect(!player.canSpeak(nil))
    }

    @Test
    internal func `REQ-SPK-2 an empty spelling says nothing`() throws {
        let voice = StandInVoice(hasAmericanVoice: true)
        SpeechPlayer(voice: voice).speak(try AmericanIPA("ˈpibədi"), spelling: "")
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
        let pronunciation = try #require(place.pronunciations.first)
        let voice = StandInVoice(hasAmericanVoice: true)
        let player = SpeechPlayer(voice: voice)
        let ipa = try #require(pronunciation.americanIPA)
        #expect(player.canSpeak(pronunciation.americanIPA))
        player.speak(ipa, spelling: place.spelling)
        #expect(voice.spoken.first?.pairs == ["Peabody=ˈpi.bə.di"])
    }
}
