// swift-format takes no access level on an extension.

/// The form a pronunciation had before D-492, by which the review's answers know it.
extension AmericanIPA {  // swiftlint:disable:this extension_access_modifier
    /// This pronunciation with each syllable that begins with a pair only because its source puts
    /// the stress mark there (REQ-SYL-3) cut as every other is: baʊˈʃjɑŋ gives baʊʃˈjɑŋ.
    ///
    /// The accepted answers of the review name a sound by its text as it was then, so the build
    /// asks them in this form (REQ-REV-5, D-492). Table 2.1 applies across a mark that moves:
    /// boʊˈɹweɪ gives bɔɹˈweɪ.
    ///
    /// - Parameter form: The form this pronunciation was made in.
    /// - Returns: The pronunciation in that form; this one when no syllable begins so.
    public func withPairsParted(form: IPAForm = .generalAmerican) -> AmericanIPA {
        guard words.joined().contains(where: \.opensAtMark) else {
            return self
        }
        let parted = words.map { word in
            var syllables = word
            for index in syllables.indices.dropFirst() where syllables[index].opensAtMark {
                let onset = syllables[index].onset
                let vowel = syllables[index].nucleus[0]
                let kept = Syllabifier.longestOnset(of: onset, before: vowel)
                syllables[index - 1].coda += onset.dropLast(kept)
                syllables[index].onset = Array(onset.suffix(kept))
            }
            return Self.tokens(of: syllables)
        }
        return (try? AmericanIPA(tokens: parted, form: form)) ?? self
    }
}
