---
name: go-review
description: Run a planned review milestone at max effort (PLAN.md §2.0, §4). Use when the go skill hands over a review (R<n>), or when the prep skill begins a review.
argument-hint: "[R<n>; default: the review planned in this session]"
effort: max
---

A skill's effort is fixed in its frontmatter, so this skill exists to run a review at `max`
(`PLAN.md` §2.0, D-47).

Read `.claude/skills/go/SKILL.md`, then do **$ARGUMENTS** (if blank, the review planned in this
session) by its instructions, from the power gate on. You have come from `go-review`, so skip
its hand-over.
