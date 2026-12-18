import Foundation
import PronounceFlow
import SwiftUI

/// About: the app's version, the dictionary's data version, and the links to the source code
/// and the privacy policy (REQ-UI-20, REQ-PRIV-4, D-250, D-257).
internal struct AboutScreen: View {
    /// The dictionary's data version; nil while it is not open.
    internal let dataVersion: String?

    /// The app's version line, from its Info.plist.
    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        return DisplayTexts.appVersionLine(version: version, build: build)
    }

    /// The screen.
    internal var body: some View {
        List {
            Section {
                Text(verbatim: appVersion)
                if let dataVersion {
                    Text(verbatim: DisplayTexts.dictionaryVersionLine(dataVersion))
                }
            }
            Section {
                // REQ-PRIV-3: links open in the browser; the app makes no request itself.
                if let url = DisplayTexts.repositoryURL {
                    Link(destination: url) {
                        Text(DisplayTexts.sourceCode)
                    }
                }
                if let url = DisplayTexts.privacyPolicyURL {
                    Link(destination: url) {
                        Text(DisplayTexts.privacyPolicy)
                    }
                }
            }
        }
        .navigationTitle(Text(DisplayTexts.about))
    }
}
