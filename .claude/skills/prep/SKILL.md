---
name: prep
description: Plan a milestone or review (PLAN.md §2.1), collect the owner's decisions and setup, then begin it. Use when the user types /prep or asks to plan, prepare, or start a milestone or review.
argument-hint: "[M<n> or R<n>; default: the next unticked item in PLAN.md §5]"
effort: max
---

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
3. Write the final planning output and every decision, word for word, to `docs/prep/<ID>.md`,
   and show that output in the conversation.
4. Begin the work:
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
       `/go <ID>`
     - **Not yet:** run `.claude/scripts/power-gate.sh --release`, then end the turn with one
       line saying to type `/go <ID>` when ready.
