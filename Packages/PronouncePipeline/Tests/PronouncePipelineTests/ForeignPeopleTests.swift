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

    @Test
    internal func `REQ-GEN-13 the guide's own sound for each person scores every word`() throws {
        let people = try ForeignPeople(root: EvaluationTests.repository)
        let lines = people.items.map { item in "\(item.spelling)|\(item.accepted[0])|||" }
        let scored = people.score(lines)
        // R8-44: a word with no mark of stress is compared by its sounds, and is right.
        #expect(
            scored.first?.hasPrefix("1304 of 1304 words close")
                == true && scored.first?.contains("600 of 600 whole names") == true,
            "\(scored.prefix(4))")
        #expect(scored.count == 1)
    }

    @Test
    internal func `REQ-GEN-13 a word without a mark of stress is right with its sounds alone`() {
        let people = ForeignPeople(items: [
            ForeignNames.Item(
                spelling: "Junichiro Koizumi",
                person: "A",
                accepted: ["dʒuˈnitʃɪɹoʊ koʊizumi"])
        ])
        let right = [
            "Junichiro Koizumi|dʒuˈnitʃɪɹoʊ ˌkoʊiˈzumi|||",
            "Junichiro Koizumi|dʒuˈnitʃɪɹoʊ koʊizumi|||",
        ]
        let wrong = "Junichiro Koizumi|dʒuˈnitʃɪɹoʊ ˌkoʊiˈzumə|||"
        for line in right {
            #expect(people.score([line]).first?.hasPrefix("2 of 2 words close") == true, "\(line)")
        }
        #expect(people.score([wrong]).first?.hasPrefix("1 of 2 words close") == true)
    }
}
