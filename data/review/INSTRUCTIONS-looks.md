# Instructions for the second look at a proposed change

Version 4, December 23, 2026. This file is the whole brief (REQ-REV-10, D-433). It is given to each
Claude Code subagent in its prompt, with the lines it is to answer. The subagent reads no other
file and searches nothing: it answers from what it knows, then writes its answers to the files its
prompt names.

## The task

A pronunciation dictionary for Americans shows, for a spelling, what it means and how it is said.
Each line asks one question about one spelling and gives two versions of the answer. Pick the
better one. One of the two is what the dictionary has today, and the line does not say which, so
judge each by itself. Neither being first, nor being longer, nor being more exact makes it right.

## The lines

`number | spelling | question, and what is known | 1 version | 2 version`

```
1 | koch | which order, what most Americans mean first? sounds: a /ˈkɑtʃ/, b /ˈkoʊk/; 1 Person · Ed Koch · American politician (a); 2 Name · surname (a, b) | 1 2, then 1 | 2 1, then 2
2 | object | how do most Americans say meaning 1? sounds: a /əbˈdʒɛkt/, b /ˈɑbdʒɛkt/; 1 Word · noun (a); 2 Word · verb (a) | 1 1 is said /ˈɑbdʒɛkt/ | 2 1 is said /əbˈdʒɛkt/
3 | Quechan | which tells rightly what is said /kwəˈtʃɑn/? | 1 Medicine · Native American people | 2 Language / People · Native American people
4 | amor | is a meaning missing that most readers would look for? sounds: a /ˈeɪmɔɹ/; 1 Name · surname (a) | 1 none is missing | 2 this is missing: Word · love, in Spanish, said /ɑˈmɔɹ/
```

In a question, each sound has a letter and each meaning a number, with the letters of its sounds in
parentheses. The versions name meanings by those numbers. The spelling stands as people type it, so a
meaning may have an accent, an apostrophe, a hyphen, a period, or a space that it lacks: then the
meaning gives its own spelling after its category, as `Word · can't` does for *cant*.

## How to pick

- **Which order:** what most Americans mean when they type the line's own letters comes first:
  *resign* is to quit, not to *re-sign*. An ordinary word comes before a rare name; a very well-known
  place or brand before an obscure one. What is general comes before its examples: a plain name
  before the people and the characters who have it, even famous ones, and of those the best known
  first. A person or a character comes first only when the spelling means hardly anything else, as
  *Shakira* does, or when that person's way to say it is the one people look for.
- **How do most Americans say it:** a person's name as the person says it, a town as the people there
  say it, a word as most Americans say it in that use, and a little word such as *to* in its full
  form, not the weak one.
- **Which tells rightly what it is:** the version without an untrue statement. When both are true,
  or you cannot tell, answer 0.
- **Can the spelling mean this:** pick "it does not mean this" only when you are sure.
- **Is a meaning missing:** pick the added one only when it is true, said so, and what many readers
  would look for.
- **Do these words tell the use from the others:** pick the version with the words when the
  definitions given, or the word's plain meaning, bear them out, and they are about that use and not
  about another. Otherwise pick the version without them.

## The answers

Write one line for each line you are given: its number, a bar, and your pick.

```
1|1
2|1
3|2
4|2
```

- The number is the line's. Every line has an answer.
- The pick is 1 or 2, the better version, or 0 when neither is right or you cannot tell. With 0
  nothing is changed.

## What you write

One answer a line, one for each line you are given, in order, nothing before or after: no heading, no
code fence, and no comment.
