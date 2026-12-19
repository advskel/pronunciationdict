import PronounceFallback
import PronounceKit
import Testing

/// Tests of how the evaluation asks an engine and writes its answers, the same on the Mac and on
/// an iPhone (REQ-EVAL-4, REQ-FB-10, D-294).
@Suite(.timeLimit(.minutes(1)))
internal struct EvaluationRunTests {
    @Test
    internal func `D-294 the set's lines give the queries, spelling, kind, and context`() {
        let text = """
            {"spelling": "Agawam", "kind": "place", "context": "Agawam, Massachusetts", "prons": []}
            {"spelling": "lead", "kind": "word", "context": null, "category": "same-spelling"}
            {"kind": "word"}

            """
        #expect(
            EvaluationQuery.read(text) == [
                EvaluationQuery(
                    spelling: "Agawam", kind: "place", context: "Agawam, Massachusetts"),
                EvaluationQuery(spelling: "lead", kind: "word"),
            ])
    }

    @Test
    internal func `REQ-EVAL-4 an item's line names it and holds the answer's records`() {
        let query = EvaluationQuery(spelling: "Kamala \"K\"", kind: "person", context: "a/b")
        #expect(
            EvaluationRun.line(for: query, records: ["{\"x\": 1}", "{\"y\": 2}"])
                == "{\"spelling\": \"Kamala \\\"K\\\"\", \"kind\": \"person\", "
                + "\"context\": \"a/b\", \"answer\": [{\"x\": 1}, {\"y\": 2}]}")
        #expect(
            EvaluationRun.line(for: EvaluationQuery(spelling: "zzqx", kind: "word"), records: [])
                == "{\"spelling\": \"zzqx\", \"kind\": \"word\", \"context\": \"\", \"answer\": []}"
        )
    }

    @Test
    internal func `REQ-FB-10 the spelling is asked as a search asks it, warmed up first`()
        async
        throws
    {
        let record = try Record(
            spelling: "Leominster",
            kind: .place,
            pronunciations: [RecordPronunciation(ipa: "ˈlɛmɪnstɚ", reviewed: false)],
            context: "Leominster, Massachusetts"
        )
        let engine = StubEngine("apple-model", replies: [.invalid, .records([record])])
        let query = EvaluationQuery(
            spelling: "Leominster", kind: "place", context: "Leominster, Massachusetts")
        let line = await EvaluationRun.answer(query, fallback: Fallback(engines: [engine]))
        // The invalid first answer is asked once more (REQ-FB-9).
        #expect(engine.queries == ["Leominster", "Leominster"])
        #expect(engine.prewarms == 1)
        #expect(line == EvaluationRun.line(for: query, records: [RecordWriter.line(for: record)]))
        let silent = StubEngine("apple-model", replies: [.nothing])
        #expect(
            await EvaluationRun.answer(query, fallback: Fallback(engines: [silent]))
                == EvaluationRun.line(for: query, records: []))
    }
}
