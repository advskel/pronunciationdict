/// An accepted answer of the lists `order` and `say`, one line of `data/review/order-<n>.jsonl` or
/// `say-<n>.jsonl` (REQ-REV-6, REQ-REV-7).
///
/// A meaning is named by its place in its group's own order (`ReviewGroup`) and a sound by its
/// IPA, so that the answer says the same whatever the order today is.
internal struct SpellingAnswer: Codable, Hashable, Sendable {
    /// The JSON names of the fields.
    private enum CodingKeys: String, CodingKey {
        /// `add`.
        case additions = "add"

        /// `doubt`.
        case doubts = "doubt"

        /// `print`.
        case fingerprint = "print"

        /// `fix`.
        case fixes = "fix"

        /// `ipa`.
        case ipa = "ipa"

        /// `key`.
        case key = "key"

        /// `order`.
        case order = "order"

        /// `say`.
        case sounds = "say"

        /// `use`.
        case uses = "use"
    }

    /// The search key of the spelling.
    internal let key: String

    /// The fingerprint of its entries; the answer holds only for them (REQ-REV-5).
    internal let fingerprint: String

    /// The first meanings, the one most Americans mean first.
    internal var order: [Int] = []

    /// The IPA of the sound most Americans use, by a meaning's place.
    internal var sounds: [String: String] = [:]

    /// What is wrong about a meaning.
    internal var fixes: [ReviewFix] = []

    /// The meanings to add.
    internal var additions: [ReviewAddition] = []

    /// The IPA of the sounds that look wrong.
    internal var doubts: [String] = []

    /// The explainer of a split word's use, by the meaning's place.
    internal var uses: [String: String] = [:]

    /// The pronunciation the reviewer expects, where ours is not the same.
    internal var ipa: String?

    /// Whether it says no more than that the spelling was looked at (REQ-REV-14).
    internal var isEmpty: Bool {
        order.isEmpty && sounds.isEmpty && fixes.isEmpty && additions.isEmpty && doubts.isEmpty
            && uses.isEmpty && ipa == nil
    }

    /// Makes an answer that says nothing yet.
    ///
    /// - Parameters:
    ///   - key: The search key of the spelling.
    ///   - fingerprint: The fingerprint of its entries.
    internal init(key: String, fingerprint: String) {
        self.key = key
        self.fingerprint = fingerprint
    }

    /// Reads an answer, whose fields but the first two may each be missing.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: An error for a field of another type.
    internal init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        key = try fields.decode(String.self, forKey: .key)
        fingerprint = try fields.decode(String.self, forKey: .fingerprint)
        order = try fields.decodeIfPresent([Int].self, forKey: .order) ?? []
        sounds = try fields.decodeIfPresent([String: String].self, forKey: .sounds) ?? [:]
        fixes = try fields.decodeIfPresent([ReviewFix].self, forKey: .fixes) ?? []
        additions = try fields.decodeIfPresent([ReviewAddition].self, forKey: .additions) ?? []
        doubts = try fields.decodeIfPresent([String].self, forKey: .doubts) ?? []
        uses = try fields.decodeIfPresent([String: String].self, forKey: .uses) ?? [:]
        ipa = try fields.decodeIfPresent(String.self, forKey: .ipa)
    }

    /// What the answer says of its entries that a later one, whose line had another heading, says
    /// nothing of (REQ-REV-5, D-457): how a meaning is said, what is wrong, and what is missing.
    ///
    /// The later one alone says what comes first, which it was asked for, and how a spelling of
    /// one meaning is said, which each such answer gives.
    ///
    /// - Parameter later: The later answer about the same entries.
    /// - Returns: The rest of this one.
    internal func rest(after later: Self) -> Self {
        let gone = Set(later.fixes.filter(\.isGone).map { String($0.meaning) })
        let isOpen = { (place: String) in !gone.contains(place) }
        var rest = Self(key: key, fingerprint: fingerprint)
        rest.sounds = sounds.filter { place, sound in
            isOpen(place) && later.sounds[place] == nil && !later.doubts.contains(sound)
        }
        rest.fixes = fixes.filter { fix in
            !later.fixes.contains { $0.meaning == fix.meaning }
                && !(fix.isGone && later.order.contains(fix.meaning))
        }
        rest.additions = additions.filter { addition in
            !later.additions.contains { $0.kind == addition.kind }
        }
        rest.doubts = doubts.filter { sound in
            !later.doubts.contains(sound) && !later.sounds.values.contains(sound)
        }
        rest.uses = uses.filter { place, _ in isOpen(place) && later.uses[place] == nil }
        return rest
    }

    /// Writes an answer, without the fields that say nothing.
    ///
    /// - Parameter encoder: The encoder.
    /// - Throws: An error of the encoder.
    internal func encode(to encoder: any Encoder) throws {
        var fields = encoder.container(keyedBy: CodingKeys.self)
        try fields.encode(key, forKey: .key)
        try fields.encode(fingerprint, forKey: .fingerprint)
        try fields.encodeIfPresent(order.isEmpty ? nil : order, forKey: .order)
        try fields.encodeIfPresent(sounds.isEmpty ? nil : sounds, forKey: .sounds)
        try fields.encodeIfPresent(fixes.isEmpty ? nil : fixes, forKey: .fixes)
        try fields.encodeIfPresent(additions.isEmpty ? nil : additions, forKey: .additions)
        try fields.encodeIfPresent(doubts.isEmpty ? nil : doubts, forKey: .doubts)
        try fields.encodeIfPresent(uses.isEmpty ? nil : uses, forKey: .uses)
        try fields.encodeIfPresent(ipa, forKey: .ipa)
    }
}
