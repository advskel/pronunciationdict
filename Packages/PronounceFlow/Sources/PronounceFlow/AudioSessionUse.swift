#if os(iOS)
    import AVFAudio
#endif

/// The app's audio session while a word is said; the Mac, where the tests run, has none.
internal enum AudioSessionUse {
    /// Takes the playback session, which plays on silent, lowering other audio and pausing
    /// spoken audio (REQ-UI-30).
    ///
    /// A session that fails leaves speech to try anyway.
    internal static func begin() {
        #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            let options: AVAudioSession.CategoryOptions = [
                .duckOthers, .interruptSpokenAudioAndMixWithOthers,
            ]
            try? session.setCategory(.playback, mode: .spokenAudio, options: options)
            try? session.setActive(true)
        #endif
    }

    /// Gives the audio back, so that other apps' audio returns (D-337).
    internal static func end() {
        #if os(iOS)
            try? AVAudioSession.sharedInstance()
                .setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }
}
