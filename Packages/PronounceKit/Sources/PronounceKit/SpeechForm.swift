/// Makes what the system's US English voice is given to speak an American English
/// pronunciation: the IPA in the style Apple's voice reads (`03` §8, D-333).
///
/// A speech form is made only here, each time a pronunciation is spoken, and never stored
/// (REQ-SPK-3, REQ-ENT-8).
public enum SpeechForm {
    /// The speech form of each word of a pronunciation (REQ-SPK-1, D-338).
    ///
    /// Each word's syllables (`03` §4, without REQ-SYL-4) are joined by dots, each stress mark at
    /// the start of its syllable after the dot, a tie bar inside each two-letter phoneme, and a
    /// dot that REQ-IPA-4 writes inside a syllable kept: *Billerica* bɪlˈɹɪkə gives bɪl.ˈɹɪ.kə.
    ///
    /// - Parameter ipa: An American English pronunciation, in either form.
    /// - Returns: One speech form for each of its words, in order.
    public static func words(of ipa: AmericanIPA) -> [String] {
        ipa.words.map { syllables in
            var written = ""
            for (index, syllable) in syllables.enumerated() {
                if index > 0 {
                    written.append(IPASymbols.dot)
                }
                switch syllable.stress {
                case .primary:
                    written.append(IPASymbols.primaryMark)

                case .secondary:
                    written.append(IPASymbols.secondaryMark)

                case .unstressed:
                    break
                }
                var previous: String?
                for phoneme in syllable.phonemes {
                    if let previous, IPASymbols.twoLetterPhonemes.contains(previous + phoneme) {
                        written.append(IPASymbols.dot)
                    }
                    written += tied(phoneme)
                    previous = phoneme
                }
            }
            return written
        }
    }

    /// The parts of a spelling the voice is given, each with the speech form it says
    /// (REQ-SPK-2, D-339).
    ///
    /// The spelling is split at spaces (P-KEY-5) when that gives as many words as the
    /// pronunciation has; else at every separator of REQ-KEY-5 (spaces, commas, hyphens, and
    /// slashes), empty pieces dropped, when that does; otherwise the whole spelling carries all
    /// the speech forms, joined by spaces.
    ///
    /// - Parameters:
    ///   - spelling: The spelling shown on the card.
    ///   - ipa: Its American English pronunciation.
    /// - Returns: The parts in order, or none for an empty spelling.
    public static func parts(of spelling: String, saying ipa: AmericanIPA) -> [SpeechPart] {
        let forms = words(of: ipa)
        guard !spelling.isEmpty else {
            return []
        }
        let atSpaces = pieces(of: spelling) { scalar in
            !SpellingKeys.isHyphen(Character(scalar)) && SpellingKeys.isSpaceOrHyphen(scalar)
        }
        let atSeparators = pieces(of: spelling) { scalar in
            SpellingKeys.isSpaceOrHyphen(scalar) || SpellingKeys.wordBreaks.contains(scalar)
        }
        for ranges in [atSpaces, atSeparators] where ranges.count == forms.count {
            return zip(ranges, forms).map { SpeechPart(range: $0, speechForm: $1) }
        }
        let whole = spelling.startIndex..<spelling.endIndex
        return [SpeechPart(range: whole, speechForm: forms.joined(separator: " "))]
    }

    /// A phoneme with a tie bar between its two letters, if it is a two-letter phoneme of
    /// REQ-IPA-3.
    ///
    /// - Parameter phoneme: A phoneme.
    /// - Returns: The phoneme as the speech form writes it.
    private static func tied(_ phoneme: String) -> String {
        guard IPASymbols.twoLetterPhonemes.contains(phoneme),
            let first = phoneme.unicodeScalars.first
        else {
            return phoneme
        }
        let rest = String(String.UnicodeScalarView(phoneme.unicodeScalars.dropFirst()))
        return String(first) + String(IPASymbols.tieBar) + rest
    }

    /// The non-empty pieces of a spelling between the scalars that part it.
    ///
    /// - Parameters:
    ///   - spelling: A spelling.
    ///   - parts: Whether a scalar parts two pieces.
    /// - Returns: The range of each piece, in order.
    private static func pieces(
        of spelling: String, partedBy parts: (Unicode.Scalar) -> Bool
    ) -> [Range<String.Index>] {
        let scalars = spelling.unicodeScalars
        var ranges: [Range<String.Index>] = []
        var start: String.Index?
        for index in scalars.indices {
            if parts(scalars[index]) {
                if let begun = start {
                    ranges.append(begun..<index)
                    start = nil
                }
            } else if start == nil {
                start = index
            }
        }
        if let begun = start {
            ranges.append(begun..<scalars.endIndex)
        }
        return ranges
    }
}
