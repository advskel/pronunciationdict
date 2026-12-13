@testable import PronounceStore

/// Contents with one part replaced, for tests of the writer's refusals.
extension DictionaryContents {
    /// The same contents with another data version.
    ///
    /// - Parameter dataVersion: The data version.
    /// - Returns: The new contents.
    internal func replacing(dataVersion: String) -> Self {
        Self(dataVersion: dataVersion, sources: sources, entries: entries, searchKeys: searchKeys)
    }

    /// The same contents with other sources.
    ///
    /// - Parameter sources: The sources.
    /// - Returns: The new contents.
    internal func replacing(sources: [DictionarySource]) -> Self {
        Self(dataVersion: dataVersion, sources: sources, entries: entries, searchKeys: searchKeys)
    }

    /// The same contents with other entries.
    ///
    /// - Parameter entries: The entries.
    /// - Returns: The new contents.
    internal func replacing(entries: [IndexedEntry]) -> Self {
        Self(dataVersion: dataVersion, sources: sources, entries: entries, searchKeys: searchKeys)
    }

    /// The same contents with other `search_key` rows.
    ///
    /// - Parameter searchKeys: The rows.
    /// - Returns: The new contents.
    internal func replacing(searchKeys: [SearchKeyRow]) -> Self {
        Self(dataVersion: dataVersion, sources: sources, entries: entries, searchKeys: searchKeys)
    }
}
