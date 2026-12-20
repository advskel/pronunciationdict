import Foundation
import Testing

@testable import PronounceFlow

/// Tests of the Timing check, its figures, and the lookup's time on the Debug line
/// (REQ-UI-32, REQ-UI-24, P-DEV-3, P-DEV-4, D-369).
@MainActor
@Suite(.timeLimit(.minutes(1)))
internal struct TimingCheckTests {
    @Test
    internal func `REQ-UI-32 the figures are the times at 50, 95, and 99 percent, and the worst`() {
        let times = (1...200).map { Duration.milliseconds($0) }
        let figures = TimingFigures(times: times.reversed())
        #expect(figures.count == 200)
        #expect(figures.p50 == .milliseconds(101))
        #expect(figures.p95 == .milliseconds(191))
        #expect(figures.p99 == .milliseconds(199))
        #expect(figures.worst == .milliseconds(200))
        #expect(
            figures.line == "p50 101.00 ms, p95 191.00 ms, p99 199.00 ms, worst 200.00 ms, n 200")
        let one = TimingFigures(times: [.microseconds(1_250)])
        #expect(one.line == "p50 1.25 ms, p95 1.25 ms, p99 1.25 ms, worst 1.25 ms, n 1")
        #expect(TimingFigures(times: []).line == "n 0")
    }

    @Test
    internal func `REQ-UI-32 the check times every group and the lookups on the dictionary`()
        async
    {
        let check = TimingCheck(dictionaryURL: FixtureDictionary.url)
        #expect(check.phase == .ready)
        await check.run()
        guard case .finished(let lines) = check.phase else {
            Issue.record("not finished: \(check.phase)")
            return
        }
        #expect(lines.first?.hasPrefix("data ") == true)
        #expect(lines[1].hasPrefix("key list "))
        for name in ["prefix", "typo", "two words", TimingQueries.missingGroup] {
            #expect(lines.contains { $0.hasPrefix("\(name): ") }, "no line for \(name)")
        }
        #expect(lines.contains { $0.hasPrefix("suggestions, all: p50 ") })
        #expect(lines.contains { $0.hasPrefix("exact lookups: p50 ") })
    }

    @Test
    internal func `REQ-UI-32 a dictionary that cannot be opened fails the check`() async {
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("no-such-dictionary.sqlite")
        let check = TimingCheck(dictionaryURL: missing)
        await check.run()
        #expect(check.phase == .failed)
    }

    @Test
    internal func `REQ-UI-24 a lookup is timed from its submit until its first card shows`()
        async
    {
        let clock = ManualClock()
        let model = SearchModel(clock: FlowClock(clock)) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        await model.start()
        model.firstCardAppeared()
        #expect(model.lookupTime == nil)
        model.query = "Peabody"
        await model.submit()
        clock.advance(by: .milliseconds(12))
        model.firstCardAppeared()
        #expect(model.lookupTime == .milliseconds(12))
        // A second appearance of the same card changes nothing.
        clock.advance(by: .milliseconds(5))
        model.firstCardAppeared()
        #expect(model.lookupTime == .milliseconds(12))
    }

    @Test
    internal func `REQ-UI-24 the lookup's Debug line and the check's texts are in the catalog`()
        throws
    {
        #expect(
            DisplayTexts.lookupLine(of: .microseconds(12_340))
                == "Lookup 12.3 ms until the first card")
        #expect(try DisplayTextsTests.shown(DisplayTexts.timingCheck) == "Timing check")
        #expect(try DisplayTextsTests.shown(DisplayTexts.startTiming) == "Start")
        #expect(try DisplayTextsTests.shown(DisplayTexts.shareFigures) == "Share figures")
        #expect(try DisplayTextsTests.shown(DisplayTexts.timingRunning) != nil)
        #expect(try DisplayTextsTests.shown(DisplayTexts.timingFailed) != nil)
    }

    @Test
    internal func `D-380 the screen's warm-up card is read once the dictionary opens`() async {
        let model = SearchModel(clock: FlowClock(ManualClock())) {
            await OpenedDictionary.open(url: FixtureDictionary.url)
        }
        #expect(model.warmUpCard == nil)
        await model.start()
        #expect(model.warmUpCard?.spelling == "the")
        #expect(model.warmUpCard?.pronunciations.isEmpty == false)
    }
}
