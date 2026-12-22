import Foundation
import Observation
import PronounceStore

/// The Timing check of a Debug build: times the suggestion searches and the exact lookups on
/// the full dictionary, through the same code as the search screen, and gives the figures to
/// copy or share (REQ-UI-32, P-DEV-3, P-DEV-4, P-DEV-6, D-369).
///
/// The app shows it only in a Debug build, which is compiled with the Release build's
/// optimization when the figures are read (D-369). Nothing is logged (REQ-PRIV-6).
@MainActor
@Observable
public final class TimingCheck {
    /// Where a run stands.
    public enum Phase: Sendable, Equatable {
        /// Not started.
        case ready

        /// Loading the key list and timing.
        case running

        /// Done: the report's lines.
        case finished([String])

        /// The dictionary could not be opened or read.
        case failed
    }

    /// Where the run stands.
    public private(set) var phase = Phase.ready

    /// Opens the dictionary to time.
    @ObservationIgnored private let opener: SearchModel.Opener

    /// Makes a check of the bundled dictionary, or of another.
    ///
    /// - Parameter dictionaryURL: The dictionary to time.
    public convenience init(dictionaryURL: URL?) {
        self.init { await OpenedDictionary.open(url: dictionaryURL) }
    }

    /// Makes a check with its own way of opening the dictionary.
    ///
    /// - Parameter opener: Opens the dictionary.
    public init(opener: @escaping SearchModel.Opener) {
        self.opener = opener
    }

    /// Times the queries of `TimingQueries` on a dictionary, off the main actor (REQ-ARCH-5):
    /// the key list's load, each group of suggestion searches, and the exact lookups until
    /// their cards are built (P-DEV-3, P-DEV-4, P-DEV-6).
    ///
    /// - Parameters:
    ///   - opened: The dictionary.
    ///   - clock: The clock the times are taken on.
    /// - Returns: The report's lines.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read, or the key list
    ///   cannot be loaded.
    @concurrent
    nonisolated public static func report(on opened: OpenedDictionary, clock: FlowClock)
        async throws(DictionaryReadError) -> [String]
    {
        let loader = KeyListLoader(clock: clock)
        await loader.start(reading: opened.reader)
        guard let list = await loader.finished() else {
            throw .database("the key list could not be loaded")
        }
        let rows = try await opened.reader.searchKeys(after: nil, limit: Int.max)
        let load = TimingFigures.milliseconds(list.loadTime)
        var lines = [
            "data \(opened.dataVersion), keys \(rows.count)",
            "key list \(list.byteCount) bytes, load \(load)",
        ]
        let search = SuggestionSearch(reader: opened.reader, keyList: list)
        var all: [Duration] = []
        for group in TimingQueries.groups(rows) {
            var times: [Duration] = []
            for query in group.queries {
                let elapsed = clock.start()
                _ = try await search.suggestions(for: query)
                times.append(elapsed())
            }
            all += times
            lines.append("\(group.name): \(TimingFigures(times: times).line)")
            if group.name == TimingQueries.missingGroup {
                // R3-35: the keystrokes past the longest prefix, where no key starts with the
                // text any more and the typo walk works hardest.
                let from = TimingQueries.prefixLengths.upperBound
                let late = zip(group.queries, times).filter { $0.0.count >= from }.map(\.1)
                let figures = TimingFigures(times: late)
                lines.append("\(group.name), from letter \(from): \(figures.line)")
            }
        }
        lines.append("suggestions, all: \(TimingFigures(times: all).line)")
        let lookups = try await lookupFigures(rows: rows, on: opened, loader: loader, clock: clock)
        lines.append("exact lookups: \(lookups.line)")
        return lines
    }

    /// Times each exact lookup of `TimingQueries` until its cards are built, as a submit runs it
    /// (P-DEV-4, `07` §1).
    ///
    /// - Parameters:
    ///   - rows: The dictionary's keys.
    ///   - opened: The dictionary.
    ///   - loader: The loaded key list.
    ///   - clock: The clock the times are taken on.
    /// - Returns: The figures.
    /// - Throws: `DictionaryReadError` when the dictionary cannot be read.
    nonisolated private static func lookupFigures(
        rows: [SearchKeyRow], on opened: OpenedDictionary, loader: KeyListLoader, clock: FlowClock
    ) async throws(DictionaryReadError) -> TimingFigures {
        let lookup = Lookup(reader: opened.reader, keyList: loader)
        let builder = CardBuilder(sources: opened.sources)
        var times: [Duration] = []
        for text in TimingQueries.lookups(rows) {
            let elapsed = clock.start()
            let outcome = try await lookup.outcome(for: text, correcting: true, turnedDown: [])
            _ = builder.cards(for: outcome.entries, typed: outcome.text)
            times.append(elapsed())
        }
        return TimingFigures(times: times)
    }

    /// Opens the dictionary, loads its key list, times every query, and keeps the report; does
    /// nothing while a run is under way.
    public func run() async {
        if phase == .running {
            return
        }
        phase = .running
        guard case .success(let opened) = await opener(),
            let lines = try? await Self.report(on: opened, clock: .continuous)
        else {
            phase = .failed
            return
        }
        phase = .finished(lines)
    }

    /// Lets the check go with its screen.
    deinit {
        // Nothing to release: a run keeps nothing open once it ends.
    }
}
