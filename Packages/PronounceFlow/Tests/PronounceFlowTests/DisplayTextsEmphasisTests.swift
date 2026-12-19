import Foundation
import Testing

@testable import PronounceFlow

/// Tests of the lines with values in italics, and of what VoiceOver says (REQ-UI-15,
/// REQ-A11Y-1).
internal struct DisplayTextsEmphasisTests {
    /// The parts of a line, each with whether it is emphasized.
    ///
    /// - Parameter line: The line.
    /// - Returns: Its runs' texts, and whether each is emphasized.
    private static func runs(_ line: AttributedString) -> [(String, Bool)] {
        line.runs.map { run in
            (String(line[run.range].characters), run.inlinePresentationIntent == .emphasized)
        }
    }

    @Test
    internal func `REQ-UI-15 the correction line has its period, the correction in italics`() {
        let runs = Self.runs(DisplayTexts.showingResults(for: "Worcester"))
        #expect(runs.map(\.0) == ["Showing results for ", "Worcester", "."])
        #expect(runs.map(\.1) == [false, true, false])
        let instead = Self.runs(DisplayTexts.searchInstead(for: "worcseter"))
        #expect(instead.map(\.0) == ["Search instead for ", "worcseter", "."])
        #expect(instead.map(\.1) == [false, true, false])
    }

    @Test
    internal func `REQ-UI-15 a built card's parts are each in italics, joined by the catalog`() {
        let runs = Self.runs(DisplayTexts.builtFromLine(["walk", "route"]))
        #expect(runs.map(\.0) == ["from ", "walk", " + ", "route"])
        #expect(runs.map(\.1) == [false, true, false, true])
        let base = Self.runs(DisplayTexts.builtFromLine(["walk"]))
        #expect(base.map(\.0) == ["from ", "walk"])
    }

    @Test
    internal func `REQ-SEC-4 a value that looks like a word or Markdown is shown as it is`() {
        // The value "from" is placed by position, not found inside "from".
        let runs = Self.runs(DisplayTexts.builtFromLine(["fr"]))
        #expect(runs.map(\.0) == ["from ", "fr"])
        let markdown = Self.runs(DisplayTexts.showingResults(for: "*x* [y](z)"))
        #expect(markdown.map(\.0) == ["Showing results for ", "*x* [y](z)", "."])
    }

    @Test
    internal func `REQ-A11Y-1 VoiceOver says "IPA", then the IPA without slashes (D-331)`() {
        #expect(DisplayTexts.spokenIPA("ˈpibədi") == "IPA, ˈpibədi")
        #expect(String(localized: DisplayTexts.opensDataSourcesHint) == "Opens Data Sources")
    }
}
