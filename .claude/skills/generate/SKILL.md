---
name: generate
description: Run chunks of bulk AI answers end to end (D-322) - gaps, one pronunciation-generator subagent per chunk, check-generated, and a commit for each accepted chunk. Use when the user types /generate.
argument-hint: "[count of chunks, or all; default 1]"
effort: medium
---

Run **$ARGUMENTS** chunks of AI answers (blank means 1), one after another, as D-322 and
REQ-GEN-1 to -6 say. `all` means no count: keep going until `gaps` has no gaps left, the weekly
limit cuts the run off, or P-GEN-8 stops it (step 3), whichever comes first. Anything else that
is not a whole number from 1 is refused in one line, before the power gate (`docs/spec/08-ai-answers-evaluation.md` §2). Commands run from the
repository's root; `pp` below is
`swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline`.

1. Run `.claude/scripts/power-gate.sh` first (D-42). If it exits non-zero, send a
   `PushNotification` such as `/generate not started: battery 20%, not charging`, say so in one
   line, and end the turn.
2. Run `pp gaps --count 0`. Every chunk it lists as waiting is resumed before any new one: a
   cut-off interrupted it (D-314). With none waiting, run `pp gaps --count 1` for the next.
3. For each chunk, in turn, until the count is done:
   1. Run `pp gaps --unanswered <chunk>`. Its first line is `# next part <n>`; the rest are the
      lines no part answers yet. With no line left, go to step 3.4.
   2. Give them to one `pronunciation-generator` subagent (P-GEN-1), in the foreground. Its
      prompt holds `data/generated/INSTRUCTIONS.md` whole, between lines of equals signs, then
      the parts rule (D-314): "write your answers as you go, in parts of 50 lines (P-GEN-6),
      each part a new file written once with the Write tool, as soon as its 50 answers are done:
      the first 50 to `<root>/data/work/gaps/<chunk>.part-<n>.jsonl`, the next 50 to part
      `<n+1>`, and so on; the last part holds the rest", then the lines, in order. Never tell it
      which lines are canaries, and give it nothing else: it reads no file (REQ-GEN-3).
   3. If the subagent stopped before answering every line (a cut-off, such as the weekly limit),
      go back to step 3.1 later: the parts written are kept. If the limit is reached, stop and
      report which chunk waits.
   4. Run `pp check-generated <chunk>`.
      - **Accepted:** run `swift test --package-path Packages/PronouncePipeline --filter
        GeneratedData`. When it passes, commit only `data/generated/<chunk>.jsonl` and
        `data/generated/log.jsonl`, on `main`, with the message `AI answers: <chunk>` and a body
        naming REQ-GEN-5 and D-322 and the verdict line, ending with the attribution trailer.
        This commit needs no `make check` (D-322). Never push.
      - **Rejected:** its parts were deleted; generate it again from step 3.1. After P-GEN-8
        (3) rejections of one chunk in a row, stop and report the three verdicts.
   5. Note the minutes the chunk took. Then, if more chunks are due (always, for `all`), run
      `pp gaps --count 1`. When it prints `No gaps are left in the lists of P-GEN-5.`, the run
      is finished: stop, whatever the count.
4. Never rebuild the dictionary here: accepted chunks reach the app at a rebuild that the owner
   asks for, or the release's (REQ-GEN-10, D-321).
5. Run `.claude/scripts/power-gate.sh --release`, then report, after a `PushNotification`
   such as `/generate: 3 chunks accepted, committed`: each chunk with its verdict, its time,
   and its commit; why the run stopped (the count reached, no gaps left, the weekly limit, or
   P-GEN-8); any chunk waiting; and how many chunks of the run are left (`pp gaps`
   counts them only as it writes them, so give the lists' totals from D-313).
