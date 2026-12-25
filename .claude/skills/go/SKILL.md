---
name: go
description: Build a planned milestone (PLAN.md §2.2, §2.3), then report and notify. Use when the user types /go, or when the prep skill begins a build milestone (M<n>). A review (R<n>) goes to go-review instead (D-104).
argument-hint: "[M<n>; default: the milestone planned in this session]"
model: claude-opus-5-6
effort: medium
---

<!-- The model is named by its full ID: the short name `opus` can mean an older Opus than the newest
one, depending on the version of Claude Code (PLAN.md §2.0). -->

Do **$ARGUMENTS** (if blank, the item planned in this session). This is step 3 of the flow in
`PLAN.md` §2.0. Either planning found nothing for the owner to decide or set up (D-43), or the
owner has approved.

**Right command first (D-104).** If you were invoked as `/go` and the item is a review (`R<n>`),
do nothing else: say in one line that reviews run at `max` effort through `/go-review` (D-47) and
that the owner should type `/go-review <ID>`, then end the turn. Do not hand the item over, and
do not run the power gate. (When `go-review` sends you here to follow these instructions, the
item is a review and this check does not apply.)

Otherwise, before anything else, run `.claude/scripts/power-gate.sh` (§2.0). If it exits
non-zero, send a `PushNotification` such as `M3 not started: battery 20%, not charging`, say so
in one line, and end the turn, doing none of the work.

Read `docs/mistakes.md` (D-493), then `docs/prep/<ID>.md`. If that file is missing and the item has open decisions, stop
and say so.

- **Build milestone:** follow `PLAN.md` §2.2, then §2.3.
- **Review milestone:** follow §4.1, then §4.2. Add each finding to `docs/reviews/R<n>.md` as
  soon as it is confirmed, and note each checklist item when it is finished, so nothing waits
  for the end.
- **Resuming:** if the work is already partly done (a typed reply ended the turn and brought the
  session's effort back, say, or a compaction happened), check `docs/prep/`, the boxes in
  `PLAN.md`, `docs/reviews/`, `git status`, and `git log`, then carry on from there.
- **After an interruption** (Escape, or Stop on the phone, ends the turn at once and nothing
  restarts it): answer the owner's next message first, then carry on in the same turn without
  being asked, unless the message says to stop. When you stop a gate or a build yourself, say so
  and why in the same message.
- **Testing:** targeted checks first, the full gate last (§2.3 steps 1 and 2). While building,
  run only the checks and tests for what you changed. Run `make check` only once those pass. If
  `make check` fails, fix it, re-run that piece on its own until it passes, then run the full
  gate again.
- **Decisions along the way:** use the rules of §2.0, then keep working in this turn. Every
  question stands on its own, with plain context and the technical facts (§2.0, D-105).
- **Mistakes:** when you find that you made one, add it to `docs/mistakes.md` at once, with how to
  avoid it (D-493), then carry on.
- **Last step:** after the commit, delete `docs/prep/<ID>*`. Then run
  `.claude/scripts/power-gate.sh --release` and send the report (§2.3), with its
  `PushNotification` first, for example `M3 done: gate green, committed` or
  `M3 stopped: make check fails, 2 merge tests`. If the work stopped, keep the prep files.
