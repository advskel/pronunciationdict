import Testing

@testable import PronounceKit

/// Tests of the entry (`04` §1).
internal struct EntryTests {
    /// A pronunciation from one dictionary source.
    ///
    /// - Parameters:
    ///   - ipa: The pronunciation.
    ///   - label: Its label.
    ///   - note: Its note, if any.
    /// - Returns: The pronunciation.
    /// - Throws: `EntryError` if it were invalid.
    private static func pron(
        _ ipa: String = "ˈpibədi",
        label: PronunciationLabel = .local,
        note: String? = nil
    ) throws -> Pronunciation {
        try Pronunciation(
            ipa: ipa,
            language: .americanEnglish,
            label: label,
            sources: [SourceCode(rawValue: "wikipedia")],
            confidence: 0.85,
            note: note
        )
    }

    /// The error making an entry with a given spelling and detail throws.
    ///
    /// - Parameters:
    ///   - spelling: The spelling.
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - detail: The detail.
    ///   - pronunciations: The pronunciations.
    /// - Returns: The error, or nil when the entry is valid.
    private static func error(
        spelling: String,
        kind: EntryKind,
        context: String,
        detail: String?,
        _ pronunciations: [Pronunciation]
    ) -> EntryError? {
        do {
            _ = try Entry(
                spelling: spelling,
                kind: kind,
                pronunciations: pronunciations,
                context: context,
                detail: detail
            )
            return nil
        } catch {
            return error
        }
    }

    /// The error making an entry throws.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - context: The context.
    ///   - pronunciations: The pronunciations.
    /// - Returns: The error, or nil when the entry is valid.
    private static func error(
        kind: EntryKind,
        context: String,
        pronunciations: [Pronunciation]
    ) -> EntryError? {
        do {
            _ = try Entry(
                spelling: "Peabody",
                kind: kind,
                pronunciations: pronunciations,
                context: context
            )
            return nil
        } catch {
            return error
        }
    }

    /// An entry whose American pronunciations come from some sources, one pronunciation for each
    /// list.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - sources: The source codes of each American pronunciation.
    ///   - original: Whether a Wiktionary original in another language is there too.
    /// - Returns: The entry, spelled *Dont*.
    /// - Throws: `EntryError` for a broken rule.
    private static func sounded(
        _ kind: EntryKind, _ sources: [[String]], original: Bool = false
    ) throws -> Entry {
        var pronunciations = try sources.enumerated().map { place, codes in
            try Pronunciation(
                ipa: place == 0 ? "dɑnt" : "dɔnt",
                language: .americanEnglish,
                label: place == 0 ? .common : .also,
                sources: codes.map(SourceCode.init(rawValue:)),
                confidence: 0.9
            )
        }
        if original {
            pronunciations.append(
                try Pronunciation(
                    ipa: "dɔnt",
                    language: try #require(LanguageTag("nl")),
                    label: .original,
                    sources: [SourceCode(rawValue: "wiktionary")],
                    confidence: 0.9
                ))
        }
        return try Entry(spelling: "Dont", kind: kind, pronunciations: pronunciations)
    }

    @Test
    internal func `REQ-ENT-1 an entry is a spelling in a context`() throws {
        let entry = try Entry(
            spelling: "Peabody",
            kind: .place,
            pronunciations: [Self.pron()],
            context: "Peabody, Massachusetts",
            detail: "city in Essex County"
        )
        #expect(entry.spelling == "Peabody")
        #expect(entry.kind == .place)
        #expect(entry.context == "Peabody, Massachusetts")
        #expect(entry.detail == "city in Essex County")
        #expect(entry.pronunciations.map(\.ipa) == ["ˈpibədi"])
    }

    @Test
    internal func `REQ-ENT-2 an entry of any kind may have a context, and need not`() throws {
        let prons = [try Self.pron()]
        // D-415: *real*, a word, with the context "Spanish real"; a record of one has none.
        for kind in EntryKind.allCases {
            #expect(Self.error(kind: kind, context: "", pronunciations: prons) == nil)
            #expect(Self.error(kind: kind, context: "Peabody", pronunciations: prons) == nil)
        }
    }

    @Test
    internal func `REQ-ENT-9 an entry without a context or a fictional one is plain`() throws {
        let prons = [try Self.pron()]
        let isPlain = { (kind: EntryKind, context: String) throws(EntryError) in
            try Entry(spelling: "Zelda", kind: kind, pronunciations: prons, context: context)
                .isPlain
        }
        #expect(try isPlain(.name, ""))
        #expect(try isPlain(.brand, ""))
        #expect(try isPlain(.fiction, "The Legend of Zelda"))
        #expect(try !isPlain(.brand, "Zelda, Inc."))
        #expect(try !isPlain(.place, "Zelda, Kentucky"))
    }

    @Test
    internal func `REQ-ENT-2 a specific entry sits beside the generic one`() throws {
        let prons = [try Self.pron()]
        let name = try Entry(spelling: "Peabody", kind: .name, pronunciations: prons)
        let place = try Entry(
            spelling: "Peabody",
            kind: .place,
            pronunciations: prons,
            context: "Peabody, Massachusetts"
        )
        #expect(name != place)
        #expect(name.spelling == place.spelling)
    }

    @Test
    internal func `REQ-ENT-3 an entry has at least one pronunciation, in display order`() throws {
        #expect(Self.error(kind: .word, context: "", pronunciations: []) == .noPronunciations)
        let first = try Self.pron()
        let second = try Self.pron("ˈpibɑdi", label: .also)
        let entry = try Entry(spelling: "Peabody", kind: .name, pronunciations: [second, first])
        #expect(entry.pronunciations.map(\.ipa) == ["ˈpibɑdi", "ˈpibədi"])
    }

    @Test
    internal func `REQ-REC-3 an entry refuses the text a record refuses (R1-20)`() throws {
        let prons = [try Self.pron()]
        let error = { (spelling: String, kind: EntryKind, context: String, detail: String?) in
            Self.error(spelling: spelling, kind: kind, context: context, detail: detail, prons)
        }
        #expect(error("", .word, "", nil) == .emptyText("spelling"))
        #expect(error(" Peabody", .word, "", nil) == .paddedText("spelling"))
        #expect(error("Peabody\u{00A0}", .word, "", nil) == .paddedText("spelling"))
        #expect(error("Pea\nbody", .word, "", nil) == .controlCharacter("spelling"))
        #expect(error("...", .word, "", nil) == .emptySearchKey)
        #expect(error("Peabody", .place, " ", nil) == .paddedText("context"))
        #expect(
            error("Peabody", .place, "A\u{2028}B", nil) == .controlCharacter("context"))
        #expect(error("Peabody", .word, "", "") == .emptyText("detail"))
        #expect(error("Peabody", .word, "", "a name ") == .paddedText("detail"))
        #expect(error("Peabody", .word, "", "surname") == nil)
    }

    @Test
    internal func `REQ-REC-3 an entry refuses the same pronunciation twice (R1-20)`() throws {
        let first = try Self.pron()
        let again = try Self.pron(label: .common)
        #expect(
            Self.error(kind: .name, context: "", pronunciations: [first, again])
                == .duplicatePronunciation("ˈpibədi"))
        let other = try Self.pron("ˈpibɑdi", label: .also)
        #expect(Self.error(kind: .name, context: "", pronunciations: [first, other]) == nil)
    }

    @Test
    internal func `REQ-ENT-5 lead is one word entry with two pronunciations noted`() throws {
        let verb = try Self.pron("lid", label: .common, note: "verb")
        let noun = try Self.pron("lɛd", label: .also, note: "noun: metal")
        let lead = try Entry(spelling: "lead", kind: .word, pronunciations: [verb, noun])
        #expect(lead.pronunciations.compactMap(\.note) == ["verb", "noun: metal"])
    }

    @Test
    internal func `REQ-ENT-6 a name's detail says surname or given name`() throws {
        let entry = try Entry(
            spelling: "Peabody",
            kind: .name,
            pronunciations: [Self.pron()],
            detail: "surname"
        )
        #expect(entry.kind == .name)
        #expect(entry.detail == "surname")
    }

    @Test
    internal func `REQ-ENT-8 nothing holds a respelling`() throws {
        let entry = try Entry(spelling: "Peabody", kind: .name, pronunciations: [Self.pron()])
        let recordPron = RecordPronunciation(ipa: "ˈpibədi")
        let record = try Record(spelling: "Peabody", kind: .name, pronunciations: [recordPron])
        let values: [Any] = [entry, try Self.pron(), record, recordPron]
        for value in values {
            let labels = Mirror(reflecting: value).children.compactMap(\.label)
            #expect(!labels.isEmpty)
            #expect(!labels.contains { $0.lowercased().contains("respell") }, "\(labels)")
        }
    }

    @Test
    internal func `REQ-FLOW-10 a bare possessive is one word with nothing more to it`() throws {
        let isBare = { (spelling: String, kind: EntryKind, context: String) in
            try Entry(
                spelling: spelling,
                kind: kind,
                pronunciations: [Self.pron()],
                context: context
            )
            .isBarePossessive
        }
        #expect(try isBare("months'", .word, ""))
        #expect(try isBare("France’s", .place, ""))
        #expect(try isBare("Olympus'", .brand, ""))
        // A brand's own name, a contraction, an article's title, a name of two words, and words
        // that are none.
        #expect(try !isBare("Wendy's", .brand, ""))
        #expect(try !isBare("It’s", .word, ""))
        #expect(try !isBare("Job's", .science, "Job's tears"))
        #expect(try !isBare("St. John's", .place, ""))
        #expect(try !isBare("months", .word, ""))
        #expect(try !isBare("s", .word, ""))
    }

    @Test(arguments: [
        // Only the AI answers give it: a rare name, which gives way to an entry of another kind.
        (EntryKind.name, [["generated"]], false, true),
        (.name, [["generated"], ["generated"]], false, true),
        // A Wiktionary original beside the AI's American sound does not make a source of it.
        (.name, [["generated"]], true, true),
        // Any source of an American sound gives the name, in any of its pronunciations.
        (.name, [["cmudict"]], false, false),
        (.name, [["generated", "cmudict"]], false, false),
        (.name, [["generated"], ["wikipedia"]], false, false),
        // The table of pinyin is no AI answer: a Chinese name is no rare name.
        (.name, [["pinyin"]], false, false),
        (.name, [["generated", "pinyin"]], false, false),
        // Only a `name` can be one.
        (.word, [["generated"]], false, false),
        (.place, [["generated"]], false, false),
        (.brand, [["generated"]], false, false),
    ])
    internal func `D-521 an entry is a name from the AI alone when no source gives its sound`(
        kind: EntryKind, sources: [[String]], original: Bool, isFromAIAlone: Bool
    ) throws {
        let entry = try Self.sounded(kind, sources, original: original)
        #expect(entry.isNameFromAIAlone == isFromAIAlone)
    }
}
