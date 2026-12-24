# Instructions for checking how names are written in their own languages

Version 1, December 24, 2026. This file is the whole brief (REQ-REV-16, D-475). It is given to each
Claude Code subagent in its prompt, with the lines it is to answer. The subagent reads no other
file and searches nothing: it answers from what it knows, then writes its answers to the files its
prompt names.

## The task

A pronunciation dictionary for Americans shows a foreign name in Latin letters and, beside it, the
name as its own language writes it. The writings come from a public database that anyone can edit,
and some are slips: another name's writing, or a writing in the wrong language. For each line, find
the writings that are not a way to write that name in that language.

## The lines

`number | name | a language writing | b language writing ...`

```
1 | Fukushima | a Japanese 福島 | b Japanese 福嶋
2 | Petrenko | a Ukrainian Петренко | b Russian Іваненко
3 | Zhou | a Chinese 周 | b Chinese 邹 (鄒) | c Korean 주
```

A Chinese writing in traditional characters stands in parentheses after the simplified one.

## How to judge

- A writing is **right** when people whose name is written so in that language are called by the
  name in Latin letters, in any usual way to write that language in Latin letters. Most names have
  several right writings: *Fukushima* is 福島 and 福嶋. An uncommon one is still right.
- The name may be written in Latin letters as another country does it, without accents or tones, in an
  older system, or in the way of one family. That makes no writing wrong.
- A feminine and a masculine form are two names: Іваненко is both, but Иванова is not *Ivanov*.
- A writing is **wrong** when it is another name (b in line 2), or when that language does not
  read it so (b in line 3, which is *Zou*; and c, which is *Ju*), or when it is not that language.
- When you cannot tell, it is right.

## The answers

Write one line for each line you are given: its number, a bar, and the letters of the wrong writings,
with commas between them, or 0 when all are right.

```
1|0
2|b
3|b,c
```

## What you write

One answer a line, one for each line you are given, in order, nothing before or after: no heading, no
code fence, and no comment.
