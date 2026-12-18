import PronounceFlow
import PronounceStore
import SwiftUI

/// Data Sources: the dictionary's license and where to download it, then each source with its
/// license, credit, and link, read from the dictionary (REQ-UI-19, REQ-READ-4, REQ-LIC-3).
internal struct DataSourcesScreen: View {
    /// The sources, in rank order.
    internal let sources: [DictionarySource]

    /// The screen.
    internal var body: some View {
        List {
            Section {
                Text(DisplayTexts.dictionaryLicense)
                if let url = DisplayTexts.dictionaryDownloadURL {
                    Link(destination: url) {
                        Text(DisplayTexts.downloadDictionary)
                    }
                }
            }
            Section {
                ForEach(sources, id: \.code) { source in
                    row(source)
                }
            }
        }
        .navigationTitle(Text(DisplayTexts.dataSources))
    }

    /// A source's name, license, credit, and link.
    ///
    /// - Parameter source: The source.
    /// - Returns: The row.
    private func row(_ source: DictionarySource) -> some View {
        VStack(alignment: .leading) {
            // REQ-SEC-4: text from the dictionary is shown as plain text only.
            Text(verbatim: source.name)
                .font(.headline)
            Text(verbatim: DisplayTexts.licenseLine(of: source.license))
                .font(.subheadline)
            if !source.credit.isEmpty {
                Text(verbatim: source.credit)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let url = URL(string: source.url), url.scheme == "https" {
                Link(destination: url) {
                    Text(verbatim: source.url)
                }
                .font(.footnote)
            }
        }
    }
}
