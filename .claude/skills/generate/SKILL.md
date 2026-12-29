---
name: generate
description: Run chunks of bulk AI answers end to end (D-322, D-343) - gaps, one pronunciation-generator subagent per chunk with up to P-GEN-9 at once, check-generated, and a commit for each accepted chunk; the chunks of the category pass (REQ-CAT-6) or of a list of the review (REQ-REV); or the direct calls for missing names and well-known people (REQ-GEN-12). Use when the user types /generate.
argument-hint: "[categories, review [list], or direct [list]] [count of chunks, or all; default 1]"
model: claude-opus-5-6
effort: medium
---

<!-- The model is named by its full ID: the short name `opus` can mean an older Opus than the newest
one, depending on the version of Claude Code (PLAN.md §2.0). -->

Run **$ARGUMENTS** chunks of AI answers (blank means 1), up to P-GEN-9 (100) at once, as D-322,
D-343, D-344, and REQ-GEN-1 to -6 say. This skill also takes `all`, its own shorthand for no
count: keep going until `gaps` has no gaps left, the weekly limit cuts the run off, or P-GEN-8
stops it (step 3), whichever comes first. `categories`, `review`, or `direct`, the last two with or without a
list, before the count picks another kind of chunk (the last three sections). Any other argument that is not a
whole number from 1 is refused in one line, before the power gate. Commands run from the
repository's root; `pp` below is
`swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline`.

1. Run `.claude/scripts/power-gate.sh` first (D-42). If it exits non-zero, send a
   `PushNotification` such as `/generate not started: battery 20%, not charging`, say so in one
   line, and end the turn.
2. Run `pp gaps --count 0`. Every chunk it lists as waiting is resumed before any new one: a
   cut-off interrupted it (D-314). Then fill the batch to P-GEN-9 chunks (or to the count, if
   smaller) with `pp gaps --count <n>`; REQ-GEN-6 keeps each spelling in one chunk only.
3. Run the chunks of the batch together (D-343), each through these steps on its own, all in one
   workflow (D-468; load the `workflow-authoring` skill before writing it). The `env` of
   `.claude/settings.json` lets one workflow run the whole batch at once. Only when the lines do
   not fit one script (512 KB), use several workflows, started together:
   1. Run `pp gaps --unanswered <chunk>`. Its first line is `# next part <n>`; the rest are the
      lines no part answers yet. With no line left, go to step 3.4.
   2. Give them to one `pronunciation-generator` subagent (P-GEN-1), in the background. Its
      prompt holds `data/generated/INSTRUCTIONS.md` whole, between lines of equals signs, then
      the parts rule (D-314): "write your answers as you go, in parts of 50 lines (P-GEN-6),
      each part a new file written once with the Write tool, as soon as its 50 answers are done:
      the first 50 to `<root>/data/work/gaps/<chunk>.part-<n>.jsonl`, the next 50 to part
      `<n+1>`, and so on; the last part holds the rest", then the lines, in order. Before the lines of
      a `world-names` chunk, whose rules differ, the prompt says "The lines below are of the list
      `world-names`." (D-470). Never tell it
      which lines are canaries, and give it nothing else: it reads no file (REQ-GEN-3).
   3. If the subagent stopped before answering every line (a cut-off, such as the weekly limit),
      go back to step 3.1 later: the parts written are kept. If the limit is reached, stop and
      report which chunk waits.
   4. When its subagent finishes, run `pp check-generated <chunk>`. Check and commit one chunk
      at a time, since every commit adds to `log.jsonl`.
      - **Accepted:** run `swift test --package-path Packages/PronouncePipeline --filter
        GeneratedData`. When it passes, commit only `data/generated/<chunk>.jsonl` and
        `data/generated/log.jsonl`, on `main`, with the message `AI answers: <chunk>` and a body
        naming REQ-GEN-5 and D-322 and the verdict line, ending with the attribution trailer.
        This commit needs no `make check` (D-322). Never push. If the tests fail, the chunk's
        file and its log line are already written: delete `data/generated/<chunk>.jsonl` and
        that chunk's line of `log.jsonl` (its spellings go back to `gaps`), commit nothing,
        and stop the run, reporting the failing tests.
      - **Rejected:** its parts were deleted; generate it again from step 3.1. After P-GEN-8
        (3) rejections of one chunk in a row, stop and report the three verdicts.
   5. Note the minutes the batch took. When every chunk of the batch is committed or waiting,
      and more chunks are due (always, for `all`), go back to step 2 for the next batch. When
      `gaps` prints that no gaps are left (`No gaps are left in the lists of P-GEN-5.`; without
      `--headwords` it says `in the other lists`, since it cannot know), the run is finished once the
      batch under way is done: start no new chunk, whatever the count.
4. Never rebuild the dictionary here: accepted chunks reach the app at a rebuild that the owner
   asks for, or the release's (REQ-GEN-10, D-321).
   Before the first run of a new list, the generator's score on it is shown to the owner
   (REQ-GEN-9, REQ-EVAL-5).
5. Run `.claude/scripts/power-gate.sh --release`, then report, after a `PushNotification`
   such as `/generate: 3 chunks accepted, committed`: each chunk with its verdict, its time,
   and its commit; why the run stopped (the count reached, no gaps left, the weekly limit, or
   P-GEN-8); any chunk waiting; and how many chunks of the run are left (`pp gaps`
   counts them only as it writes them: D-313 has the totals of `places`, `surnames`,
   `given-names`, and `words`; for a later list of P-GEN-5, say that the rest is not counted).

## The category pass

With `categories` as the first word (`/generate categories all`), the chunks are those of
REQ-CAT-6 (`05` §4.1), run the same way with these differences:

- A `build` must have written `data/out/uncategorized.jsonl` and `data/out/category-controls.jsonl`
  since the last accepted chunk: `pp categories` does not know what was accepted after it.
- `pp categories --count <n>` writes the chunks, `pp categories --unanswered <chunk>` gives a
  waiting chunk's lines, and `pp check-categories <chunk>` judges it. The prompt holds
  `data/categories/INSTRUCTIONS.md` whole, and the parts go to
  `data/work/categories/<chunk>.part-<n>.jsonl`.
- Accepted chunks are committed together, with `data/categories/log.jsonl`, once the tests pass with
  `--filter CategoryData` in place of `GeneratedData`; no `make check` is needed (D-469, which the
  commit's body names with REQ-CAT-6). A series that the answers write in two ways gets one name in
  `data/categories/series.tsv`.
- An answer that names the AI's maker or its model (D-312) has that meaning taken out by hand.
- The questions that remain are asked after the next build, which lists them again.

## The review

With `review` and a list as the first words (`/generate review order all`; no list means `senses`),
the chunks are those of `05` §4.2, run as the category pass's are, with these differences:

| List | What it asks | Instructions, in `data/review/` |
|---|---|---|
| `senses` | which sounds of a word go with which use (REQ-REV-2) | `INSTRUCTIONS.md` |
| `contexts`, `search` | whether a source confirms what the AI wrote (REQ-REV-9) | `INSTRUCTIONS-contexts.md`, `INSTRUCTIONS-search.md` |
| `order` | what comes first, for a spelling with several meanings or sounds (REQ-REV-5); once more after an added meaning, or where a use has no words (REQ-REV-13) | `INSTRUCTIONS-order.md` |
| `say` | how each other spelling is said, stage B before stage C, and then the first sound of the others that only CMUdict's family gives (REQ-REV-7) | `INSTRUCTIONS-say.md` |
| `sounds` | each pronunciation that an accepted answer doubts or is far from, beside the others (REQ-REV-15) | `INSTRUCTIONS-sounds.md` |
| `natives` | which of the native spellings that only Wikidata gives a name are wrong (REQ-REV-16) | `INSTRUCTIONS-natives.md` |
| `looks` | each change proposed by an accepted answer, asked again (REQ-REV-10) | `INSTRUCTIONS-looks.md` |

- A `build` must have written the list's lines and its hidden ones: `data/out/senses.jsonl` and
  `data/out/sense-controls.jsonl`, or `data/out/review-<list>.jsonl` and
  `data/out/review-<list>-controls.jsonl`. For `senses`, since the last accepted chunk; `order`,
  `say`, `sounds`, and `looks` leave out by themselves what was accepted since. The changes that `order`,
  `say`, and `natives` propose are lines of `looks`, and the pronunciations they doubt lines of `sounds`, only
  after the next build, and are made at the build after their second look. What `sounds` agrees on is
  made at the next build too; a pronunciation its reviewer writes is then a line of `looks`.
- `pp review <list> --count <n>` writes the chunks, `pp review <list> --unanswered <chunk>` gives a
  waiting chunk's lines, and `pp check-review <chunk>` judges it. `--lines <n>` asks another number
  of lines a chunk, and `review say --shown` ends each line with our pronunciation (both for the
  pilot of M31).
- `contexts` and `search` need `pp review-evidence` after the last build: it writes their lines and
  the definitions that `order` gives with a split word (REQ-REV-8), so run it before the `build` that
  comes before `order`. Run it again before a last `search`, which otherwise lists what is answered
  already. `search` takes the lines `contexts` left `open`, and its subagent is
  `dictionary-searcher`, which searches the web.
- After the lines of a `say` chunk, the prompt ends with: "Before you write the first part, read down
  all of these lines once and pick out any whose category or description is untrue of its spelling.
  Those get an object with `fix`; the rest get the pronunciation alone." Without it, 156 of 400
  chunks of plain names were rejected on December 24, 2026, for planted mistakes never looked at;
  with it, 5 of 40.
- The subagent of `senses`, `sounds`, and `natives` is `dictionary-reviewer`, and that of `contexts`, `order`,
  `say`, and `looks` is `dictionary-reviewer-low` (P-REV-1); `check-review` logs the list's effort and
  takes no other, but for `say`, where a chunk that keeps failing may be asked at medium
  effort (`dictionary-reviewer`, `--effort medium`) and remade with `--lines 100` (D-483). Its prompt holds the list's instructions whole, and the parts go to
  `data/work/review/<chunk>.part-<n>.jsonl`. Never tell it that lines are hidden among the others, nor
  which version of a `looks` line, or which sound of a `sounds` line, is today's.
- Accepted chunks are committed together, one commit a group, with `data/review/log.jsonl`, and for
  `say` each chunk's `.seen` file, which names the lines it covered (REQ-REV-14). The tests to pass
  first are those of `--filter ReviewData` (D-469, which the body names with REQ-REV-3).
- An answer that names the AI's maker or its model (D-312) has that part taken out by hand.

## Direct calls

With `direct` as the first word (`/generate direct known-people all`; no list means `known-people`,
then `missing-names`), the names of REQ-GEN-14 and -15 are asked by `pp ask`, which starts `claude -p`
for each chunk; no subagent and no workflow is used.

1. Run the power gate, as above. Tell the owner the share of the week's limit at which the run will
   stop: 80% unless they named another (P-GEN-13).
2. When `data/work/direct/<list>.tsv` is missing, or older than the last build, write it with
   `pp list-names <list>`.
3. Run `pp ask <list> --chunks <n>`, without `--chunks` for `all`, in the background, and with
   `--share <percent>` when the owner named a share. It writes each line of progress at once, checks and
   saves each chunk by itself, and gets past a bad call or chunk alone (D-519, P-GEN-13): a failed call,
   or one that takes longer than 15 minutes, is made up to 3 times, and a chunk that still fails, or whose
   hidden names are too often wrong, is put aside with nothing kept. Its names are asked in the next run.
   To stop it by hand, send its process one interrupt or terminate signal and wait: it starts nothing
   new and keeps the answers of the calls under way. A second signal ends those calls, and their
   answers are lost.
4. When it ends, its last line is `done` or `stopped: <reason>`, after the list of the chunks put aside.
   Whatever the reason, what was saved is whole; do step 5 first, then:
   - **`done`, with chunks put aside:** without `--chunks`, run it once more for their names. What is
     put aside again waits for the owner. With `--chunks`, the next run asks them.
   - **The share or the limit is reached:** report it. Go on only after the limit has reset, or when the
     owner names a higher share.
   - **5 chunks in a row put aside:** look at the reasons. For failed calls, the exit status and the last
     line of the error output say what to repair (the network, the sign-in, the program); then start
     it again. For hidden names, see step 6.
   - **3 chunks in a row told no used share:** the program no longer says how much of the week's limit is
     used, so nothing would stop the run at the share. Report it, and do not start it again before the
     reading of the limit (`DirectLimit`) is repaired.
   - **A file that the log has no line for, with later files after it:** the log lost lines. Restore
     `log.jsonl`; remove no file.
5. Run `swift test --package-path Packages/PronouncePipeline --filter DirectData`. When it passes, commit
   `data/direct/` alone, on `main`, in one commit for the run, with the message
   `AI answers: <list>, chunks <first> to <last>` and a body naming REQ-GEN-12 and the counts. It needs
   no `make check` (D-322). Never push.
6. Report how many chunks were put aside and why. The run prints the hidden names of a chunk put aside
   for them, each with its answer and the accepted sounds: report those too, and do not lower the mark.
