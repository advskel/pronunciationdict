import Foundation
import PronounceKit

/// Writes a pronunciation in the one form that our sounds and a reference's are compared in
/// (REQ-EVAL-7).
internal enum SoundsAlike {
    /// A pronunciation in General American form, with the sounds of
    /// `PipelineConstants.soundsReadAlike` written one way.
    ///
    /// - Parameter sound: The pronunciation.
    /// - Returns: The form to compare.
    internal static func form(of sound: AmericanIPA) -> AmericanIPA {
        let general = (try? AmericanIPA(sound.text)) ?? sound
        let text = PipelineConstants.soundsReadAlike.reduce(general.text) { text, pair in
            text.replacingOccurrences(of: pair.0, with: pair.1)
        }
        return (try? AmericanIPA(text)) ?? general
    }
}
