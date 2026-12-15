/// One etymology template, with its arguments as text.
internal struct WiktionaryTemplate: Decodable, Sendable {
    /// The template's name, such as `bor` or `etymon`.
    internal let name: String

    /// Its arguments by name or position, such as "2" for the source language.
    internal let args: [String: String]

    /// Makes a template.
    ///
    /// - Parameters:
    ///   - name: Its name.
    ///   - args: Its arguments.
    internal init(name: String, args: [String: String]) {
        self.name = name
        self.args = args
    }

    /// Decodes a template, skipping any argument that is not text.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when a field has the wrong shape.
    internal init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: WiktionaryKey.self)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        let lossy = try container.decodeIfPresent([String: LossyText].self, forKey: .args) ?? [:]
        args = lossy.compactMapValues(\.text)
    }
}
