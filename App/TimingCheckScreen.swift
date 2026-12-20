#if DEBUG
    import PronounceFlow
    import SwiftUI
    import UIKit

    /// The Timing check, in a Debug build only: times the suggestion searches and the exact
    /// lookups on the bundled dictionary, keeps the screen awake, and shows the figures to share
    /// (REQ-UI-32, P-DEV-3, P-DEV-4, P-DEV-6, D-369).
    ///
    /// The figures match the App Store build only in a Debug build compiled with the Release
    /// build's optimization (D-369).
    internal struct TimingCheckScreen: View {
        /// The check, on the dictionary the app bundles.
        @State private var check = TimingCheck(
            dictionaryURL: Bundle.main.url(forResource: "dictionary", withExtension: "sqlite"))

        /// The screen.
        internal var body: some View {
            List {
                switch check.phase {
                case .ready:
                    Button {
                        Task { await start() }
                    } label: {
                        Text(DisplayTexts.startTiming)
                    }

                case .running:
                    ProgressView {
                        Text(DisplayTexts.timingRunning)
                    }

                case .finished(let lines):
                    ShareLink(item: lines.joined(separator: "\n")) {
                        Text(DisplayTexts.shareFigures)
                    }
                    ForEach(lines, id: \.self) { line in
                        // The figures are data, shown as they are and selectable to copy.
                        Text(verbatim: line)
                            .font(.footnote.monospacedDigit())
                            .textSelection(.enabled)
                    }

                case .failed:
                    Text(DisplayTexts.timingFailed)
                }
            }
            .navigationTitle(Text(DisplayTexts.timingCheck))
            .onDisappear {
                UIApplication.shared.isIdleTimerDisabled = false
            }
        }

        /// Runs the check with the screen kept awake.
        private func start() async {
            UIApplication.shared.isIdleTimerDisabled = true
            await check.run()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
#endif
