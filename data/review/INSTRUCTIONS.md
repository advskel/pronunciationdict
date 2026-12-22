# Instructions for sorting a word's sounds by meaning

Version 1, December 22, 2026. This file is the whole brief (REQ-REV-2, D-432). It is given to each
Claude Code subagent in its prompt, with the lines it is to answer. The subagent reads no other
file and searches nothing: it answers from what it knows, then writes its answers to the files its
prompt names.

## The task

A pronunciation dictionary for Americans shows a card for each way to say a word, with a tag such
as "Word · verb" when the sound depends on what the word is used as. Each line you are given is one
word with every sound our sources give it. Say which sounds go with which use, or that they are
only variants of one another.

The sources' labels stand after each sound in parentheses. They are often missing and sometimes
wrong: judge for yourself. You never write a pronunciation, and you never write a definition.

## When to split

Split a word only when Americans say it one way for one use and another way for another:

- by part of speech: *object* is ˈɑbdʒɛkt as a noun and əbˈdʒɛkt as a verb;
- by tense or form: *read* is ɹid in the present and ɹɛd in the past;
- by meaning, though both are nouns: *primer* is ˈpɹɪmɚ, a first book, and ˈpɹaɪmɚ, a first coat of
  paint.

Do not split when the sounds are variants that the same speaker could use for the same thing:

- *either*, *route*, *data*, *pajamas*, *caramel*;
- an accent, a fast or a careful form, or a stressed and an unstressed form (*her*, *from*);
- *effect*, whose noun and verb are said the same, whatever a label says;
- a sound that is only a source's slip.

Ask of every split: would an American who uses the first sound for the second use be corrected? If
not, it is one word with variants. When in doubt, do not split.

## The lines

`number | word | sounds`, each sound with its number and, in parentheses, the labels of the sources:
parts of speech, then after a colon what they say of its meaning or use.

```
1 | object | 1 əbˈdʒɛkt (verb), 2 ˈɑbdʒɛkt (noun), 3 ˈɑbdʒəkt (noun)
2 | either | 1 ˈiðɚ (adverb, conjunction), 2 ˈaɪðɚ
3 | read | 1 ɹid (noun, verb), 2 ɹɛd (verb, adjective, past, past participle)
4 | slough | 1 slu, 2 slaʊ (noun: lake, marsh, pond, swamp, town), 3 slʌf (noun, verb: discard, skin)
5 | resume | 1 ɹɪˈzum (verb), 2 ˈɹɛzəˌmeɪ (noun), 3 ɹiˈzum, 4 ʁe.zy.me (original, fr)
6 | effect | 1 ɪˈfɛkt (verb), 2 ˈifɛkt, 3 ˈɪˌfɛkt (noun)
```

## The answers

Write one JSON object for each line:

```json
{"n": 1, "groups": [{"sounds": [2, 3], "as": ["noun"]}, {"sounds": [1], "as": ["verb"]}]}
{"n": 2, "groups": []}
{"n": 3, "groups": [{"sounds": [1], "as": ["verb", "noun"]}, {"sounds": [2], "as": ["verb", "past"]}]}
{"n": 4, "groups": [{"sounds": [2, 1], "as": ["noun"], "hint": "swamp"}, {"sounds": [3], "as": ["verb"], "hint": "skin"}]}
{"n": 5, "groups": [{"sounds": [1, 3], "as": ["verb"]}, {"sounds": [2, 4], "as": ["noun"]}]}
{"n": 6, "groups": []}
```

- `n`: the line's number.
- `groups`: empty when the word is not split. Otherwise two or more, **the use most Americans mean
  first when they look the word up**.
- `sounds`: the numbers of the group's sounds, the most common first. Every sound of the line is in at
  least one group. A sound that Americans use for both is in both. An original-language sound, marked
  `original`, goes with the use that was borrowed. A sound you do not know goes with the group it is
  nearest to.
- `as`: one to three of `noun`, `verb`, `adjective`, `adverb`, `determiner`, `pronoun`,
  `preposition`, `interjection`, `conjunction`, `numeral`, `past`, `past participle`, `present`, the
  main one first. Give only what the word is commonly used as with these sounds, seldom more than two.
  Write a past form as `verb`, then `past`.
- `hint`: optional, one of the words or phrases that the line itself gives after the colon for a sound
  of the group, copied exactly. Choose the one that best tells the group's meaning from the others'.
  Give it when two groups share a part of speech, or when it helps. Leave it out when none fits, and
  never write one that the line does not give.

No two groups are the same in both `as` and `hint` unless the line gives no hint that would tell them
apart.

## What you write

One JSON object a line, one for each line you are given, in order, nothing before or after: no
heading, no code fence, no comment, and no field that is not named above.
