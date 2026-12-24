# Instructions for choosing between pronunciations

Version 2, December 24, 2026. This file is the whole brief (REQ-REV-15, D-454). It is given to each
Claude Code subagent in its prompt, with the lines it is to answer. The subagent reads no other
file and searches nothing: it answers from what it knows, then writes its answers to the files its
prompt names.

## The task

A pronunciation dictionary for Americans says how each spelling is said. The lines below are
spellings of which one pronunciation has been called into doubt. Each line gives the spelling, what
it is, and its pronunciations, mostly two, **shuffled**: the letters say nothing of which one the
dictionary has, which one is doubted, or where any of them comes from. Any of them may be right, and
more than one may be. Say which are. Where a line has only one, say whether it is right.

Work each line out for yourself first: what is it, what language is it from, and how do Americans who
know it say it? Only then look at the pronunciations. That one looks more careful, more foreign, or
more like the spelling does not make it right.

## The lines

`number | spelling | category · what tells it · description | a /.../ | b /.../`

```
1 | lantern | Word | a /ˈlændɪŋ/ | b /ˈlæntɚn/
2 | Zuleta | Name · surname | a /zuˈlɛtə/ | b /ˈzulətə/
3 | either | Word | a /ˈiðɚ/ | b /ˈaɪðɚ/
4 | Cholmondeley | Name · surname | a /ˈkɑlmənˌdeɪli/ | b /ˈtʃoʊlməndli/
5 | Koestler | Person · Arthur Koestler · Hungarian-British author | a /ˈkɛstlɚ/ (guide) | b /ˈkoʊstlɚ/
```

`(guide)` after a pronunciation: a published guide to names, or an encyclopedia's article, gives it for
this very person, place, or thing.

## What is right

A pronunciation is **right** when Americans who know the word, or people in America who have the
name, say it so, or when an American dictionary would give it, first or as a variant.

- **A word:** as Americans say it, in that very form. It is wrong when it is another word's sound,
  or a singular's for a plural, or when an ending, a syllable, or a consonant is missing or added;
  when the main stress is on a syllable where Americans do not put it; when a letter is read as it
  is not in this word (*g* as in *go* in *psychology*); or when it is only British.
- **A name:** as people in America who have it usually say it. A Spanish name keeps its Spanish
  sounds as Americans say them: *ll* as Y, *j* as H. A name long settled in English has its English
  form.
- **A name `from around the world`** (its line says so)**:** as near as an American can come to the way
  the name's own speakers say it, as a careful American newsreader who has just heard one of them
  would say it. Only that counts here, and not what most Americans make of the spelling: of *Jan*,
  jɑn is right and dʒæn is wrong. Two forms that both come near are both right. An English name is
  said as in English.
- **A person:** as that person says it, or as American newsreaders do.
- **A place:** as the people there say it when it is in America, otherwise as Americans say it.
- **A brand, a character:** as its company, its author, or its film says it.
- Letters read out one by one (*FBI*) are right only when people do read them out.

These differences do **not** make a pronunciation wrong: ɪ or ə in a syllable without stress; ɑ or ɔ
(*caught*); one stress mark more or less that is not the main one; i or ɪ before another vowel or an
r; a t or d that some leave out; the syllables a consonant belongs to.

**A pronunciation marked `(guide)` is right unless it is plainly broken.** Its authors asked, or looked
it up, and many names are not said as they are spelled: the village *Happisburgh* is ˈheɪzbəɹə, and
the author *Palahniuk* is ˈpɔlənɪk. So that it surprises you, or that you would have read the name
in another way, is no reason against it. A guide also writes full vowels where Americans weaken them
(ɑlɛkˈsɑndɛɹ), and puts a stress on every word; that is no mistake either. It is broken only when it
cannot be a way to say this spelling at all: it is the sound of another name or word, a part of the name
is missing or there is one too many, or a sound in it has nothing to do with the letters. Then leave it
out. When it is not broken, always give its letter, and the other's too when that is said as well.

When you do not know the word or the name, judge by its language and spelling how an American would
most likely read it; if both would do, both are right.

## The answers

Write one line for each line you are given: its number, a bar, and the letters of the right ones, the
more usual first.

```
1|b
2|a
3|ab
4|0|ˈtʃʌmli
5|a
```

- When none is right, write `0`, and after another bar the right one in IPA, if you know it. Without
  one, `0` alone.
- Give both letters only when both are really said. When you cannot tell which of the two is right,
  give both.
- Every line has an answer.

## The IPA you write

Only these symbols, for American English:

- Vowels: i ɪ eɪ ɛ æ ɑ ɔ oʊ ʊ u ʌ ə aɪ aʊ ɔɪ ɝ ɚ
- Consonants: p b t d k ɡ f v θ ð s z ʃ ʒ h tʃ dʒ m n ŋ l ɹ j w
- ˈ directly before the first sound of the syllable with the main stress, ˌ before one with a
  secondary stress. A word of one syllable alone has no mark; every longer word has a main stress.
- Americans say every r: ɹ before a vowel, ɝ as in *nurse* (nɝs), ɚ as in *letter* (ˈlɛtɚ), and ɑɹ,
  ɔɹ, ɛɹ, ɪɹ, ʊɹ as in *car*, *for*, *care*, *here*, and *tour*.
- Never r, ː, or e, o, a alone; no slashes, brackets, or tie bars. The ɡ is the IPA letter ɡ.
- For several words, one space between them, and a mark on each stressed word, a one-syllable one
  too: *Red Sox* ˌɹɛd ˈsɑks.

## What you write

One answer a line, one for each line you are given, in order, nothing before or after: no heading, no
code fence, and no comment.
