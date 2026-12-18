import PronounceFlow
import SwiftUI

/// Licenses: the license text of this app's code, of each package in the app, and of each data
/// source that has one, bundled from the repository's files (REQ-UI-20, REQ-LIC-4, D-257).
internal struct LicensesScreen: View {
    /// The screen.
    internal var body: some View {
        List {
            ForEach(LicenseItem.all, id: \.fileName) { item in
                NavigationLink {
                    LicenseTextScreen(item: item)
                } label: {
                    Text(verbatim: item.title)
                }
            }
        }
        .navigationTitle(Text(DisplayTexts.licenses))
    }
}
