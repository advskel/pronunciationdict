import Testing

/// Tests of the labels the merge gives an entry's pronunciations (REQ-MRG-4, D-111, D-114).
internal struct EntryBuilderTests {
    @Test
    internal func `REQ-MRG-4 labels from sources, AI answers, and the rest`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(
                try MergeFixture.specific(
                    "wikipedia", "Peabody", .place, ["ˈpibədi"], context: "Peabody, Massachusetts"),
                .local),
            try MergeFixture.specific(
                "voa", "Peabody", .place, ["ˈpibɑdi", "ˈpeɪbɑdi"], context: "Peabody, Massachusetts"
            ),
            try MergeFixture.word("generated", "zorbly", ["ˈzɔɹbli"]),
            try MergeFixture.word("generated", "flarn", ["flɑɹn"]),
            try MergeFixture.word("cmudict", "flarn", ["flɑɹn"]),
        ])
        let place = try #require(MergeFixture.entry(result, "Peabody", .place))
        #expect(place.pronunciations.map(\.label) == [.local, .common, .also])
        let zorbly = try #require(MergeFixture.entry(result, "zorbly", .word))
        #expect(zorbly.pronunciations[0].label == .aiAnswer)
        #expect(MergeFixture.entry(result, "flarn", .word)?.pronunciations[0].label == .common)
    }

    @Test
    internal func `D-111 common goes to the first pronunciation without a label`() throws {
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(
                try MergeFixture.specific("override", "Saoirse", .name, ["ˈsɪɹʃə"], context: ""),
                .own),
            try MergeFixture.name("misaki_gold", "Saoirse", ["ˈsɔɹʃə"]),
        ])
        let name = try #require(MergeFixture.entry(result, "Saoirse", .name))
        #expect(name.pronunciations.map(\.label) == [.own, .common])
    }

    @Test
    internal func `D-114 of two labels sources set, the higher-ranked source's is kept`() throws {
        let sayHow = try MergeFixture.specific(
            "sayhow", "Ed Koch", .person, ["ɛd ˈkɑtʃ"], context: "Ed Koch")
        let wikipedia = try MergeFixture.specific(
            "wikipedia", "Ed Koch", .person, ["ɛd ˈkɑtʃ"], context: "Ed Koch")
        let result = try MergeFixture.merge([
            try MergeFixture.labeled(sayHow, .own), try MergeFixture.labeled(wikipedia, .local),
        ])
        let person = try #require(MergeFixture.entry(result, "Ed Koch", .person))
        #expect(person.pronunciations.map(\.label) == [.local])
    }
}
