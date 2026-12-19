#if DEBUG
    import PronounceFallback
    import PronounceFlow
    import PronounceKit
    import SwiftUI
    import UIKit

    /// The evaluation run, in a Debug build only: asks Apple's on-phone model every item of the
    /// evaluation set, keeps the screen awake, shows how far it has gone, and offers the answers
    /// file to share by AirDrop (D-294).
    internal struct EvaluationScreen: View {
        /// What the screen says when the build carries no set; only a Release build lacks it,
        /// and a Release build has no such screen.
        private static let missingSet = "testset.jsonl is not in this build."

        /// The run, made from the set the Debug build carries.
        @State private var run: PhoneEvaluation?

        /// The screen.
        internal var body: some View {
            List {
                if let run {
                    rows(of: run)
                } else {
                    Text(verbatim: Self.missingSet)
                }
            }
            .navigationTitle(Text(DisplayTexts.runEvaluation))
            .task {
                run = Self.makeRun()
            }
            .onDisappear {
                UIApplication.shared.isIdleTimerDisabled = false
            }
        }

        /// A run over the bundled set, asking Apple's on-phone model as a search does (D-294).
        ///
        /// - Returns: The run, or nil when the build carries no set.
        private static func makeRun() -> PhoneEvaluation? {
            guard let url = Bundle.main.url(forResource: "testset", withExtension: "jsonl"),
                let text = try? String(contentsOf: url, encoding: .utf8)
            else {
                return nil
            }
            let file = FileManager.default.temporaryDirectory
                .appendingPathComponent(AppleModelEngine.code.rawValue + ".jsonl")
            return PhoneEvaluation(
                setText: text, fallback: Fallback(engines: [AppleModelEngine()]), file: file)
        }

        /// The run's rows: its button, its progress, and its file.
        ///
        /// - Parameter run: The run.
        /// - Returns: The rows.
        @ViewBuilder
        private func rows(of run: PhoneEvaluation) -> some View {
            switch run.phase {
            case .ready:
                Button {
                    Task { await start(run) }
                } label: {
                    Text(DisplayTexts.startEvaluation)
                }

            case .running(let done, let total):
                ProgressView(value: Double(done), total: Double(max(total, 1))) {
                    Text(verbatim: DisplayTexts.evaluationProgress(done: done, total: total))
                }

            case .finished(let file):
                ShareLink(item: file) {
                    Text(DisplayTexts.shareAnswers)
                }

            case .failed:
                Text(DisplayTexts.evaluationFailed)
            }
        }

        /// Runs the evaluation with the screen kept awake (D-294).
        ///
        /// - Parameter run: The run.
        private func start(_ run: PhoneEvaluation) async {
            UIApplication.shared.isIdleTimerDisabled = true
            await run.run()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
#endif
