import Observation

/// What the user chose to see, one for the app and shared by every window (REQ-UI-18, REQ-USR-5,
/// D-431).
@MainActor
@Observable
public final class DisplaySettings {
    /// Where the settings are kept.
    @ObservationIgnored private let store: any SettingsStore

    /// Whether every pronunciation shows its sources; off until the user turns it on.
    ///
    /// The marks of AI answers and guesses show either way (REQ-UI-12).
    public var showsSources: Bool {
        didSet { store.set(showsSources, forKey: FlowConstants.showsSourcesKey) }
    }

    /// Reads the settings.
    ///
    /// - Parameter store: Where they are kept.
    public init(store: any SettingsStore) {
        self.store = store
        showsSources = store.bool(forKey: FlowConstants.showsSourcesKey)
    }

    /// Does nothing more.
    deinit {
        // The store keeps every value as it changes.
    }
}
