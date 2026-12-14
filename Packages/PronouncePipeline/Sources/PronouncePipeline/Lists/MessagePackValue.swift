/// One value of a MessagePack document, of the kinds the word frequency list uses (D-115).
internal indirect enum MessagePackValue: Equatable {
    /// A list of values.
    case array([Self])

    /// A whole number that is not negative.
    case integer(Int)

    /// A map whose keys are texts.
    case map([String: Self])

    /// A text.
    case string(String)
}
