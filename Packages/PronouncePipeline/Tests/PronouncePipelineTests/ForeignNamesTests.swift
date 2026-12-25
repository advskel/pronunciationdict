import PronounceKit
import Testing

@testable import PronouncePipeline

/// Tests of the test before `world-names` (REQ-GEN-11, D-477).
internal struct ForeignNamesTests {
    @Test
    internal func `REQ-GEN-11 the test holds 283 names, each with what its guides say`() throws {
        let names = try ForeignNames(root: EvaluationTests.repository)
        #expect(names.items.count == 283)
        #expect(names.items.allSatisfy { !$0.accepted.isEmpty && !$0.person.isEmpty })
        #expect(Set(names.items.map { SpellingKeys.searchKey($0.spelling) }).count == 283)
    }

    @Test
    internal func `REQ-GEN-11 the first American form is scored, and a missing one is not close`() {
        let names = ForeignNames(items: [
            ForeignNames.Item(spelling: "Sato", person: "A", accepted: ["ˈsɑtoʊ"]),
            ForeignNames.Item(spelling: "Frei", person: "B", accepted: ["fɹeɪ"]),
            ForeignNames.Item(spelling: "Kazi", person: "C", accepted: ["ˈkɑzi"]),
        ])
        let lines = names.score([
            #"{"spelling": "Sato", "kind": "name", "prons": [{"ipa": "ˈsɑtoʊ"}]}"#,
            #"{"spelling": "Frei", "kind": "name", "prons": [{"ipa": "ˈbænənə"}]}"#,
            "not a record",
        ])
        #expect(
            lines == [
                "1 of 3 close (P-GEN-11: 201); the run does not start; ask the owner.",
                "Frei (B): ˈbænənə, not fɹeɪ", "Kazi (C): no answer, not ˈkɑzi",
            ])
    }
}
