import PronounceFlow
import PronounceStore
import SwiftUI

/// Data Sources: the dictionary's license, the AI's part in the entries, and where to download
/// the dictionary, then each source with its
/// license, credit, and link, read from the dictionary (REQ-UI-19, REQ-READ-4, REQ-LIC-3).
internal struct DataSourcesScreen: View {
    /// The sources, in rank order.
    internal let sources: [DictionarySource]

    /// The screen.
    internal var body: some View {
        List {
            Section {
                licenseSentence
                // REQ-UI-19, D-406: the AI's part in the entries.
                Text(DisplayTexts.categoriesByAI)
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

    /// The sentence on the dictionary's license, which opens the text of CC BY-SA 4.0 in the
    /// browser (REQ-UI-19, D-281).
    @ViewBuilder private var licenseSentence: some View {
        if let url = DisplayTexts.dictionaryLicenseURL {
            Link(destination: url) {
                Text(DisplayTexts.dictionaryLicense)
                    .multilineTextAlignment(.leading)
            }
        } else {
            Text(DisplayTexts.dictionaryLicense)
        }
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
                Text(DisplayTexts.credit(source.credit))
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
