/// The consonant letters both respelling keys read as themselves (`03` §3.6, D-173).
internal enum RespellingConsonants {
    /// b d f h k l m n p s t v w z, each its own phoneme.
    internal static let plain: [String: KeySound] = Dictionary(
        uniqueKeysWithValues: "bdfhklmnpstvwz".map { letter in
            (String(letter), KeySound.fixed([String(letter)]))
        })
}
