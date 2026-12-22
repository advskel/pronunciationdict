@testable import PronounceFlow

/// Settings kept in memory, in place of `UserDefaults` (REQ-USR-5).
internal final class StandInSettings: SettingsStore {
    /// The values, by key.
    private var values: [String: Bool] = [:]

    /// A setting's value.
    ///
    /// - Parameter defaultName: Its key.
    /// - Returns: The value; false when none was set.
    internal func bool(forKey defaultName: String) -> Bool {
        values[defaultName] ?? false
    }

    /// Keeps a setting's value.
    ///
    /// - Parameters:
    ///   - value: The value.
    ///   - defaultName: Its key.
    internal func set(_ value: Bool, forKey defaultName: String) {
        values[defaultName] = value
    }

    /// Does nothing more.
    deinit {
        // Nothing to give back.
    }
}
