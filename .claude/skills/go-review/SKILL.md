---
name: go-review
description: Run a planned review milestone (R<n>) at max effort (PLAN.md §2.0, §4). Use when the user types /go-review, or when the prep skill begins a review.
argument-hint: "[R<n>; default: the review planned in this session]"
model: claude-opus-5-6
effort: max
---

<!-- The model is named by its full ID: the short name `opus` can mean an older Opus than the newest
one, depending on the version of Claude Code (PLAN.md §2.0). -->

A skill's effort is fixed in its frontmatter, so this skill exists to run a review at `max`
(`PLAN.md` §2.0, D-47).

**Right command first (D-104).** If **$ARGUMENTS** (or, if blank, the item planned in this
session) is a build milestone (`M<n>`), do nothing else: say in one line that build milestones run
at `medium` effort through `/go` (D-47) and that the owner should type `/go <ID>`, then end the
turn. Do not run the power gate.

Otherwise, read `.claude/skills/go/SKILL.md`, then do the review by its instructions, from the
power gate on. Its "right command" check is for `/go` alone, so skip it.
