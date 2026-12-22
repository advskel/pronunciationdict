import Foundation

/// Where the app keeps its settings: `UserDefaults` in the app, a stand-in in tests (REQ-USR-5,
/// D-431).
public protocol SettingsStore {
    /// A setting's value.
    ///
    /// - Parameter defaultName: Its key.
    /// - Returns: The value; false when none was set.
    func bool(forKey defaultName: String) -> Bool

    /// Keeps a setting's value.
    ///
    /// - Parameters:
    ///   - value: The value.
    ///   - defaultName: Its key.
    func set(_ value: Bool, forKey defaultName: String)
}

/// The system's store, which only this app reads and writes (REQ-PRIV-4).
extension UserDefaults: SettingsStore {}
