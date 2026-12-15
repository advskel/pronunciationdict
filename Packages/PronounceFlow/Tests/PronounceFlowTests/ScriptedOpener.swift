@testable import PronounceFlow

/// A stand-in way to open the dictionary that gives set outcomes in turn, counts its calls, and
/// can hold its first opening until the test lets it go.
internal actor ScriptedOpener {
    /// The outcomes still to give, first first; nil stands for a cancelled opening.
    private var outcomes: [Result<OpenedDictionary, DictionaryProblem>?]

    /// Whether the first opening waits for `release()`.
    private let holdsFirst: Bool

    /// The number of openings so far.
    internal private(set) var calls = 0

    /// Lets the held opening go on.
    private var gate: CheckedContinuation<Void, Never>?

    /// Wakes a test waiting for the held opening to start.
    private var startWaiter: CheckedContinuation<Void, Never>?

    /// Makes the opener.
    ///
    /// - Parameters:
    ///   - outcomes: The outcomes to give in turn; the last is given again once the others are
    ///     used.
    ///   - holdsFirst: Whether the first opening waits for `release()`.
    internal init(_ outcomes: [Result<OpenedDictionary, DictionaryProblem>?], holdsFirst: Bool) {
        self.outcomes = outcomes
        self.holdsFirst = holdsFirst
    }

    /// Opens: gives the next outcome, after the test lets a held first opening go on.
    ///
    /// - Returns: The outcome.
    internal func open() async -> Result<OpenedDictionary, DictionaryProblem>? {
        calls += 1
        if holdsFirst, calls == 1 {
            startWaiter?.resume()
            startWaiter = nil
            await withCheckedContinuation { continuation in
                gate = continuation
            }
        }
        if outcomes.count > 1 {
            return outcomes.removeFirst()
        }
        guard let last = outcomes.last else {
            return nil
        }
        return last
    }

    /// Waits until the held opening has started.
    internal func waitUntilHeld() async {
        guard calls == 0 else {
            return
        }
        await withCheckedContinuation { continuation in
            startWaiter = continuation
        }
    }

    /// Lets the held opening go on.
    internal func release() {
        gate?.resume()
        gate = nil
    }
}
