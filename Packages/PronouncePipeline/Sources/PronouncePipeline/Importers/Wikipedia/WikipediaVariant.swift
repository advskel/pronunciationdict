import PronounceKit

/// One variant of a pronunciation template: the parameters of `{{IPAc-en}}` between `,_`, or
/// the transcription of an English `{{IPA}}` (`05` §3, D-161, D-162).
internal enum WikipediaVariant: Sendable, Hashable {
    /// Parameters of Wikipedia's accent-neutral code (`03` §3.4).
    case accentNeutral([String])

    /// A General IPA transcription (`03` §3.1).
    case generalIPA(String)

    /// The variant's readings.
    ///
    /// - Parameters:
    ///   - form: The form; a local pronunciation keeps its vowels before ɹ (REQ-IPA-10).
    ///   - spelling: The spelling pronounced, for the words in which ɒr is ɑɹ.
    /// - Returns: The readings, normalized.
    /// - Throws: `NotationError` when the reader refuses the variant.
    internal func readings(form: IPAForm, spelling: String) throws(NotationError)
        -> [AmericanIPA]
    {
        switch self {
        case .accentNeutral(let parameters):
            try WikipediaReader.readings(of: parameters, form: form, spelling: spelling)

        case .generalIPA(let text):
            try GeneralIPAReader.readings(of: text, form: form)
        }
    }
}
