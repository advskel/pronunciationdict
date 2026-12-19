import PronounceFlow
import SwiftUI

/// Licenses: the license text of this app's code, of each package in the app, and of each data
/// source that has one, bundled from the repository's files (REQ-UI-20, REQ-LIC-4, D-257).
///
/// The row of the small model's package names the weights bundled with it (D-281).
internal struct LicensesScreen: View {
    /// The screen.
    internal var body: some View {
        List {
            ForEach(LicenseItem.all, id: \.fileName) { item in
                NavigationLink {
                    LicenseTextScreen(item: item)
                } label: {
                    VStack(alignment: .leading) {
                        Text(verbatim: item.title)
                        if let detail = item.detail {
                            // D-281: what ships with the package, and where it comes from.
                            Text(verbatim: detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(Text(DisplayTexts.licenses))
    }
}
