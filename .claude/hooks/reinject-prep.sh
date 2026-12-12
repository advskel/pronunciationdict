#!/bin/sh
# After a compaction, puts the planned item's final text and decisions back in
# context word for word (PLAN.md §2.0). /go deletes docs/prep/ after its commit.
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 1
for notes in docs/prep/*-notes.md; do
  [ -e "$notes" ] || continue
  echo "Working notes survive compaction in $notes. Read them before continuing."
done
for prep in docs/prep/*.md; do
  case "$prep" in *-notes.md) continue ;; esac
  [ -e "$prep" ] || continue
  echo "Verbatim planning output and decisions, from $prep:"
  cat "$prep"
done
