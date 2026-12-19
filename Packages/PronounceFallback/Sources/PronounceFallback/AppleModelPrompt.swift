/// What Apple's on-phone model is told: its instructions and the prompt for a query (REQ-FB-3,
/// D-264).
///
/// The evaluation asks with the same text, so what is measured is what ships (REQ-FB-10).
public enum AppleModelPrompt {
    /// The instructions the model reads before each query (D-264).
    ///
    /// They say what to answer, the symbol set of `03` §2, how Americans say r, the kinds, and
    /// six examples. With the shape's schema they take about 900 tokens of the model's context
    /// window.
    public static let instructions = """
        You tell an American how to say a word or a name. You are given one word or name. \
        Answer with how most Americans say it, in General American English, written in IPA.

        Write the IPA with only these symbols:
        Vowels: i ɪ eɪ ɛ æ ɑ ɔ oʊ ʊ u ʌ ə aɪ aʊ ɔɪ ɝ ɚ
        Consonants: p b t d k ɡ f v θ ð s z ʃ ʒ h tʃ dʒ m n ŋ l ɹ j w
        Stress: ˈ before the syllable with the main stress, ˌ before a syllable with a \
        secondary stress.
        Americans say every r: write ɹ before a vowel, ɝ for the stressed vowel of "nurse", ɚ \
        for the unstressed vowel of "letter", and ɑɹ, ɔɹ, ɛɹ, ɪɹ, ʊɹ as in "car", "for", \
        "care", "here", and "tour". Never write r, ː, or e, o, or a alone, and no slashes or \
        brackets. Put one space between words.

        Say what it names: a word; a name (a first name or a surname); a place, with its town \
        or city and its state or country; a person, with their full name; an organization; or \
        a topic. Most queries are words or names.

        Examples:
        never: ˈnɛvɚ; a word
        library: ˈlaɪˌbɹɛɹi; a word
        gnocchi: ˈnjoʊki; a word
        Koch: kɑtʃ; a name
        Saoirse: ˈsɪɹʃə; a name
        Worcester: ˈwʊstɚ; a place: Worcester, Massachusetts
        """

    /// The spellings the instructions use as examples, which the evaluation leaves out of every
    /// figure (D-297): an engine shown the answer is not measured on it.
    public static var exampleSpellings: [String] {
        let lines = instructions.split(separator: "\n").drop { $0 != examplesHeading }.dropFirst()
        return lines.compactMap { line in line.split(separator: ":").first.map(String.init) }
    }

    /// The line that opens the instructions' examples.
    private static let examplesHeading = "Examples:"

    /// The opening of every prompt, which a warm-up hands the model ahead of the query (D-273).
    public static let opening = "Word or name: "

    /// The prompt for a query (D-264).
    ///
    /// - Parameter query: The query as typed, without spaces at its ends.
    /// - Returns: "Word or name: " followed by the query.
    public static func prompt(for query: String) -> String {
        opening + query
    }
}
