import Testing

/// Tests of a word beside a word that is only a name, which is said as the name spelled so
/// (REQ-WF-5, P-WF-7, D-517).
@Suite(.timeLimit(.minutes(1)))
internal struct LookupNameSidesTests {
    /// An entry of the stand-in dictionary.
    private typealias Item = StandInDictionary.Item

    /// The words and names of the queries, in the order the stand-in reader gives them.
    private static let items = [
        Item(.name, "Gadot", "ɡɑˈdoʊt"), Item(.word, "gal", "ɡæl"),
        Item(.name, "Gal", "ɡɑl", by: ["generated"]),
        Item(.word, "my", "maɪ"), Item(.name, "My", "mi"), Item(.word, "can", "kæn"),
        Item(.name, "Can", "kɑn"), Item(.word, "cousin", "ˈkʌzən"),
        Item(.name, "Cousin", "ˈkuzɪn", by: ["generated"]), Item(.name, "Vinny", "ˈvɪni"),
        Item(.word, "finding", "ˈfaɪndɪŋ"), Item(.name, "Finding", "ˈfɪndɪŋ", by: ["generated"]),
        Item(.name, "Nemo", "ˈnimoʊ"), Item(.word, "nice", "naɪs"), Item(.word, "job", "dʒɑb"),
        Item(.name, "Job", "dʒoʊb"), Item(.word, "grace", "ɡɹeɪs"),
        Item(.name, "Grace", "ɡɹɑs", by: ["generated"]), Item(.word, "period", "ˈpɪɹiəd"),
        Item(.name, "Period", "pəˈɹɑd", by: ["generated"]), Item(.word, "xi", "zaɪ"),
        Item(.name, "Xi", "ʃi", by: ["pinyin"]),
    ]

    /// The stand-in dictionary, with some words more popular than the usual.
    ///
    /// - Parameter popularity: How popular some keys are.
    /// - Returns: The dictionary.
    private static func dictionary(_ popularity: [String: Int] = [:]) -> StandInDictionary {
        StandInDictionary(items, popularity: popularity)
    }

    @Test(arguments: ["Gal Gadot", "gal gadot", "GAL GADOT", "gal Gadot", "Gal gadot"])
    internal func `REQ-WF-5 D-517 a word beside a word that is only a name is that name`(
        query: String
    ) async throws {
        #expect(try await Self.dictionary().sound(query) == "ˈɡɑl ɡɑˈdoʊt")
    }

    @Test(
        arguments: [
            (["gal": 1], "ˈɡɑl ɡɑˈdoʊt"), (["gal": 109], "ˈɡɑl ɡɑˈdoʊt"),
            (["gal": 110], "ˈɡæl ɡɑˈdoʊt"), (["gal": 111], "ˈɡæl ɡɑˈdoʊt"),
            (["gal": 255], "ˈɡæl ɡɑˈdoʊt"),
        ] as [([String: Int], String)])
    internal func `P-WF-7 D-517 a common word is a name only when a source gives the name`(
        popularity: [String: Int], sound: String
    ) async throws {
        #expect(try await Self.dictionary(popularity).sound("gal gadot") == sound)
        #expect(try await Self.dictionary(popularity).sound("Gal Gadot") == sound)
    }

    @Test(
        arguments: [
            (["finding": 109], "ˈfɪndɪŋ ˈnimoʊ"), (["finding": 110], "ˈfaɪndɪŋ ˈnimoʊ"),
            (["finding": 255], "ˈfaɪndɪŋ ˈnimoʊ"),
        ] as [([String: Int], String)])
    internal func `REQ-WF-5 D-517 finding nemo keeps the everyday word when it is common`(
        popularity: [String: Int], sound: String
    ) async throws {
        #expect(try await Self.dictionary(popularity).sound("finding nemo") == sound)
        #expect(try await Self.dictionary(popularity).sound("Finding Nemo") == sound)
    }

    @Test
    internal func `P-WF-7 D-517 a name that a source gives is a name at any popularity`()
        async throws
    {
        let sourced = [
            Item(.name, "Gadot", "ɡɑˈdoʊt"), Item(.word, "gal", "ɡæl"), Item(.name, "Gal", "ɡɑl"),
        ]
        for popularity in [1, 109, 110, 255] {
            let dictionary = StandInDictionary(sourced, popularity: ["gal": popularity])
            #expect(try await dictionary.sound("gal gadot") == "ˈɡɑl ɡɑˈdoʊt", "\(popularity)")
        }
    }

    @Test(
        arguments: [
            (["cousin": 109], "ˈmaɪ ˈkuzɪn ˈvɪni"), (["cousin": 110], "ˈmaɪ ˈkʌzən ˈvɪni"),
            ([:], "ˈmaɪ ˈkuzɪn ˈvɪni"),
        ] as [([String: Int], String)])
    internal func `P-WF-7 D-517 a function word is never a name: my cousin vinny`(
        popularity: [String: Int], sound: String
    ) async throws {
        // *My* is a name that CMUdict gives, and still *my* is the word whichever its popularity.
        #expect(try await Self.dictionary(popularity).sound("my cousin vinny") == sound)
        #expect(try await Self.dictionary(popularity).sound("My Cousin Vinny") == sound)
        let common = popularity.merging(["my": 255]) { $1 }
        #expect(try await Self.dictionary(common).sound("my cousin vinny") == sound)
    }

    @Test(arguments: ["can", "my"])
    internal func `P-WF-7 D-517 no function word is a name beside a name`(word: String)
        async throws
    {
        let sound = try await Self.dictionary().sound("\(word) vinny")
        let expected = word == "can" ? "ˈkæn ˈvɪni" : "ˈmaɪ ˈvɪni"
        #expect(sound == expected)
    }

    @Test(arguments: [
        ("nice job", "ˈnaɪs ˈdʒɑb"), ("Nice Job", "ˈnaɪs ˈdʒɑb"), ("nice Job", "ˈnaɪs ˈdʒɑb"),
        ("grace period", "ˈɡɹeɪs ˈpɪɹiəd"), ("Grace Period", "ˈɡɹeɪs ˈpɪɹiəd"),
    ])
    internal func `REQ-WF-5 D-517 where no word is only a name each is the everyday word`(
        query: String, sound: String
    ) async throws {
        // *Job* has a name that a source gives, and *Grace* and *Period* names of the AI's.
        #expect(try await Self.dictionary().sound(query) == sound)
    }

    @Test(arguments: ["Grace Xi", "grace xi", "GRACE XI"])
    internal func `REQ-WF-5 D-517 Grace Xi has no name in it, both words are everyday`(
        query: String
    ) async throws {
        // Neither word is only a name: *Grace* has a name of the AI's, *Xi* one of the pinyin
        // table's and a word beside it. What *Xi* is said as after *Grace* is D-511's, a number.
        let sound = try #require(try await Self.dictionary().sound(query))
        #expect(sound.hasPrefix("ˈɡɹeɪs "))
        #expect(!sound.contains("ɡɹɑs"))
        #expect(!sound.contains("ʃi"))
    }
}
