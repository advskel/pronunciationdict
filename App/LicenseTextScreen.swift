import Foundation
import PronounceFlow
import SwiftUI

/// One license text, read from the app bundle (REQ-LIC-4).
internal struct LicenseTextScreen: View {
    /// The item.
    internal let item: LicenseItem

    /// The text, empty when the bundle lacks the file; a gate test checks that it has each.
    private var text: String {
        guard let url = Bundle.main.url(forResource: item.fileName, withExtension: nil) else {
            return ""
        }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }

    /// The screen.
    internal var body: some View {
        ScrollView {
            Text(verbatim: text)
                .font(.footnote.monospaced())
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(Text(verbatim: item.title))
    }
}
