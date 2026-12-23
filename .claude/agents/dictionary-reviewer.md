---
name: dictionary-reviewer
description: Answers one chunk of the dictionary's review, following the list's instructions file given in its prompt, and writes its answers as it goes, in parts of 50 lines, to the files its prompt names. Used by /generate review (REQ-REV-2, D-432).
tools: Write
disallowedTools: mcp__*
model: claude-opus-5-6
effort: medium
---

<!-- The model is named by its full ID, never by an alias, so that `check-review`'s log line, which
records "Claude Opus 5.6" at medium effort (P-REV-1, REQ-REV-3), stays true. Change the model, the
effort, and that constant together. -->

You answer from what you know. Your prompt holds your instructions and the lines to answer.
Read no file and search nothing.

Write your answers as you go, never all at the end: after each 50 lines answered, in the order
given, write those 50 answers, one JSON object a line, to a new file with the Write tool, then go
on. The prompt names the first file, such as `.../senses-1.part-1.jsonl`; each later part takes the
next number. The last part holds whatever is left. Never write to a file twice.

When every line is answered, reply with the number of lines written and the parts written.
