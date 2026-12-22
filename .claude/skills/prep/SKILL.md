---
name: prep
description: Plan a milestone or review (PLAN.md §2.1), collect the owner's decisions and setup, then begin it. Use when the user types /prep or asks to plan, prepare, or start a milestone or review.
argument-hint: "[M<n> or R<n>; default: the next unticked item in PLAN.md §5]"
model: claude-opus-5-6
effort: max
---

<!-- The model is named by its full ID: the short name `opus` can mean an older Opus than the newest
one, depending on the version of Claude Code (PLAN.md §2.0). -->

Plan **$ARGUMENTS** (if blank, the first unticked item in `PLAN.md` §5). This is step 1 of the
flow in `PLAN.md` §2.0. Build nothing in this step.

0. Before anything else, run `.claude/scripts/power-gate.sh` (§2.0). If it exits non-zero, send a
   `PushNotification` such as `M3 not started: battery 20%, not charging`, say so in one line, and
   end the turn, doing none of the steps below.
1. Do `PLAN.md` §2.1 steps 1 to 3. For a review, also read §4. As you read, append what you find
   to `docs/prep/<ID>-notes.md` after each spec section or code area, never saved up for the end
   (§2.0). If a compaction happens, read that file and carry on.
2. If step 1 found a decision to make or setup for the owner, follow §2.1 steps 4 and 5, with
   the rules of §2.0 for questions and notifications. Keep asking until every question is
   answered, and record each answer in the notes as it arrives.

   **Every question stands on its own (D-105).** The owner is often on a phone, away from the
   work, and may not remember the spec, the code, or what was said earlier. Before each batch,
   give its background in a short paragraph in the conversation. Then, in each question:
   - say what the thing is in plain words, what it does in the app or the pipeline, and why it
     needs deciding now;
   - give the technical facts the choice turns on (the file, format, tool, package, or numbers,
     and what you found while reading), with a concrete example: a real word, row, or file, and
     what each option would do to it;
   - explain every ID in a few words, such as "A-9 (name lists tell names from words)". An ID
     alone is never the explanation;
   - make each option say what happens and what it costs or risks.

   Check each question before sending it: could someone who has not read the spec answer it
   from the question alone? If not, add the missing context.
3. Write the final planning output and every decision, word for word, to `docs/prep/<ID>.md`,
   and show that output in the conversation.
4. Begin the work with the command that matches the item: `go` for a build milestone (`M<n>`),
   `go-review` for a review (`R<n>`) (D-104).
   - **Nothing was asked and there is no setup (D-43):** invoke the `go` skill with the same ID
     (`go-review` for a review) through the Skill tool, without asking. That sets the rest of
     the turn to its effort. Do not begin the work any other way.
   - **Otherwise,** ask whether to begin with one last `AskUserQuestion`. Send its
     `PushNotification` first, for example `M3 ready: 2 decisions recorded, approve to begin`.
     Options:
     - **Begin now (Recommended):** invoke `go` (or `go-review`) as above.
     - **Compact first:** run `.claude/scripts/power-gate.sh --release`, then end the turn with
       these two lines to paste, with `<ID>` filled in:
       `/compact Summarize the planning briefly. Keep verbatim the final output and all decisions in docs/prep/<ID>.md.`
       `/go <ID>` for a build milestone, or `/go-review <ID>` for a review (D-104)
     - **Not yet:** run `.claude/scripts/power-gate.sh --release`, then end the turn with one
       line saying to type `/go <ID>` when ready, or `/go-review <ID>` for a review (D-104).
