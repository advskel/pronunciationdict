import Dispatch

/// Catches the signals that ask a program to end, the keyboard's interrupt and terminate, until it
/// is cancelled (REQ-GEN-12, D-519).
internal final class StopSignals {
    /// The signals.
    private static let numbers = [SIGINT, SIGTERM]

    /// What listens for each.
    private let sources: [any DispatchSourceSignal]

    /// Begins to catch the signals.
    ///
    /// - Parameter handler: Called once for each signal.
    internal init(handler: @escaping @Sendable () -> Void) {
        let queue = DispatchQueue(label: "pronounce-pipeline.signals")
        sources = Self.numbers.map { number in
            // A handler that does nothing, not `SIG_IGN`, which the calls would inherit.
            signal(number) { _ in
                // The source below does the work, outside the signal's narrow limits.
            }
            let source = DispatchSource.makeSignalSource(signal: number, queue: queue)
            source.setEventHandler { [weak source] in
                // Two signals close together come as one event.
                for _ in 0..<(source?.data ?? 1) {
                    handler()
                }
            }
            source.resume()
            return source
        }
    }

    /// Gives the signals their usual effect back.
    internal func cancel() {
        for (source, number) in zip(sources, Self.numbers) {
            source.cancel()
            signal(number, SIG_DFL)
        }
    }

    /// Has nothing to clean up; `cancel()` does it.
    deinit {
        // Nothing.
    }
}
