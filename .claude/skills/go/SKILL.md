---
name: go
description: Build a planned milestone or run a planned review (PLAN.md §2.2, §2.3, §4), then report and notify. Use when the user types /go, or when the prep skill begins the work.
argument-hint: "[M<n> or R<n>; default: the item planned in this session]"
effort: medium
---

Do **$ARGUMENTS** (if blank, the item planned in this session). This is step 3 of the flow in
`PLAN.md` §2.0. Either planning found nothing for the owner to decide or set up (D-43), or the
owner has approved.

If the item is a review (`R<n>`) and `go-review` did not send you here, invoke the `go-review`
skill with the same ID through the Skill tool and do nothing else: a review runs at `max` effort
(D-47).

Otherwise, before anything else, run `.claude/scripts/power-gate.sh` (§2.0). If it exits
non-zero, send a `PushNotification` such as `M3 not started: battery 20%, not charging`, say so
in one line, and end the turn, doing none of the work.

Read `docs/prep/<ID>.md` first. If that file is missing and the item has open decisions, stop
and say so.

- **Build milestone:** follow `PLAN.md` §2.2, then §2.3.
- **Review milestone:** follow §4.1, then §4.2. Add each finding to `docs/reviews/R<n>.md` as
  soon as it is confirmed, and note each checklist item when it is finished, so nothing waits
  for the end.
- **Resuming:** if the work is already partly done (a typed reply ended the turn and brought the
  session's effort back, say, or a compaction happened), check `docs/prep/`, the boxes in
  `PLAN.md`, `docs/reviews/`, `git status`, and `git log`, then carry on from there.
- **Testing:** targeted checks first, the full gate last (§2.3 steps 1 and 2). While building,
  run only the checks and tests for what you changed. Run `make check` only once those pass. If
  `make check` fails, fix it, re-run that piece on its own until it passes, then run the full
  gate again.
- **Decisions along the way:** use the rules of §2.0, then keep working in this turn.
- **Last step:** after the commit, delete `docs/prep/<ID>*`. Then run
  `.claude/scripts/power-gate.sh --release` and send the report (§2.3), with its
  `PushNotification` first, for example `M3 done: gate green, committed` or
  `M3 stopped: make check fails, 2 merge tests`. If the work stopped, keep the prep files.
