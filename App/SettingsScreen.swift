import PronounceFlow
import SwiftUI

/// Settings: the speaking speed (REQ-UI-33), Clear History, and the ways to Data Sources, Licenses,
/// and About (REQ-UI-18 to -20, D-257).
internal struct SettingsScreen: View {
    /// The search screen's state, for its data, sources, and data version.
    internal let model: SearchModel

    /// Whether Clear History is asking first.
    @State private var asksToClear = false

    /// The player that speaks a pronunciation, which keeps the speed.
    @Environment(SpeechPlayer.self)
    private var speech

    /// The screen.
    internal var body: some View {
        NavigationStack {
            List {
                speedSection
                clearSection
                creditsSection
                #if DEBUG
                    // D-294: the evaluation run, in a Debug build only.
                    Section {
                        NavigationLink {
                            EvaluationScreen()
                        } label: {
                            Text(DisplayTexts.runEvaluation)
                        }
                        // D-341: the Speech check, in a Debug build only.
                        NavigationLink {
                            SpeechCheckScreen()
                        } label: {
                            Text(DisplayTexts.speechCheck)
                        }
                        // REQ-UI-32, D-369: the Timing check, in a Debug build only.
                        NavigationLink {
                            TimingCheckScreen()
                        } label: {
                            Text(DisplayTexts.timingCheck)
                        }
                    }
                #endif
            }
            .navigationTitle(Text(DisplayTexts.settings))
        }
    }

    /// How fast the Listen button speaks (REQ-UI-33, D-528).
    private var speedSection: some View {
        @Bindable var player = speech
        return Section {
            Picker(selection: $player.speed) {
                ForEach(SpeechSpeed.choices, id: \.self) { speed in
                    Text(DisplayTexts.name(of: speed))
                }
            } label: {
                Text(DisplayTexts.speakingSpeed)
            }
        }
    }

    /// Clear History, which asks first, then clears recents and saved answers at once
    /// (REQ-UI-18).
    private var clearSection: some View {
        Section {
            Button(role: .destructive) {
                asksToClear = true
            } label: {
                Text(DisplayTexts.clearHistory)
            }
            .confirmationDialog(
                Text(DisplayTexts.clearHistoryQuestion),
                isPresented: $asksToClear,
                titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task { await model.userData.clearHistory() }
                } label: {
                    Text(DisplayTexts.clearHistory)
                }
                Button(role: .cancel) {
                    asksToClear = false
                } label: {
                    Text(DisplayTexts.cancel)
                }
            }
        }
    }

    /// The rows of Data Sources, Licenses, and About (REQ-UI-19, REQ-UI-20).
    private var creditsSection: some View {
        Section {
            NavigationLink {
                DataSourcesScreen(sources: model.sources)
            } label: {
                Text(DisplayTexts.dataSources)
            }
            NavigationLink {
                LicensesScreen()
            } label: {
                Text(DisplayTexts.licenses)
            }
            NavigationLink {
                AboutScreen(dataVersion: model.dataVersion)
            } label: {
                Text(DisplayTexts.about)
            }
        }
    }
}
