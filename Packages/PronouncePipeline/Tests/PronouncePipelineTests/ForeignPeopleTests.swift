import Testing

@testable import PronouncePipeline

/// Tests of the test of full names (REQ-GEN-13, D-495).
internal struct ForeignPeopleTests {
    @Test
    internal func `REQ-GEN-13 the test holds 600 people with 1304 words, each with a sound`()
        throws
    {
        let people = try ForeignPeople(root: EvaluationTests.repository)
        #expect(people.items.count == 600)
        #expect(people.items.allSatisfy { !$0.accepted.isEmpty })
        let words = people.items.map { $0.spelling.split(separator: " ").count }.reduce(0, +)
        #expect(words == 1_304)
    }

    @Test
    internal func `REQ-GEN-13 each word of a full name is scored by itself, whatever its stress`() {
        let people = ForeignPeople(items: [
            ForeignNames.Item(
                spelling: "Mana Sato", person: "A", accepted: ["ˈmɑnə ˈsɑtoʊ"]),
            ForeignNames.Item(
                spelling: "Lee Frei", person: "B", accepted: ["ˈli ˈfɹeɪ", "ˈleɪ ˈfɹaɪ"]),
            ForeignNames.Item(spelling: "Kazi Ann", person: "C", accepted: ["ˈkɑzi ˈæn"]),
        ])
        let lines = people.score([
            "Mana Sato|ˌmɑnə ˈsɑtoʊ|||", "Lee Frei|ˌleɪ ˈbænənə|||", "Kazi Ann|ˈkɑziæn|||",
        ])
        #expect(
            lines == [
                "3 of 6 words close (P-GEN-11: 830), 1 of 3 whole names; the run does not start; "
                    + "ask the owner.",
                "Lee Frei: ˌleɪ ˈbænənə, not ˈli ˈfɹeɪ, ˈleɪ ˈfɹaɪ",
                "Kazi Ann: ˈkɑziæn, not ˈkɑzi ˈæn",
            ])
    }
}
