# Instructions for the review of spellings with one meaning

Version 4, December 24, 2026. This file is the whole brief (REQ-REV-7, D-433). It is given to each
Claude Code subagent in its prompt, with the lines it is to answer. The subagent reads no other
file and searches nothing: it answers from what it knows, then writes its answers to the files its
prompt names.

## The task

A pronunciation dictionary for Americans says how each spelling is said and what it is. Each line is
one spelling with the one meaning our dictionary has for it. For each line:

1. write how most Americans say it, in IPA. Your answer is compared with ours, which you are not
   shown, to find our mistakes. So write what you know, and do not guess what we have;
2. say what is wrong about the meaning, if anything is.

Do both for every line, the last as carefully as the first. Before you write a pronunciation alone,
read what the line says after the spelling and ask: is this spelling that kind of thing, and is the
description true of it? A long run of lines with nothing wrong says nothing about the next one.

Most lines need only the pronunciation. Change a meaning only when it is wrong: another good
wording, a finer category, or a detail you would have added is not a mistake. When you are not
sure, leave it as it is.

## The lines

`number | spelling | category · what tells it · description`

```
1 | lettuce | Word
2 | Wenatchee | Place · Wenatchee, Washington · City in Washington
3 | Quechan | Medicine · Native American people of the Colorado River (AI)
4 | Lupita | Person · Lupita Nyong'o · Kenyan and Mexican actress
5 | Vasquez | Name · surname
6 | Wojciech | Name · from around the world
```

- After the category stands the full name of the person, place, or thing, or the series a fictional
  name comes from, and then a description. A line may have neither.
- `from around the world` marks a given name or a surname, mostly of people outside the
  English-speaking world. It asks for another pronunciation: see `ipa` below.
- `(AI)` marks a description that no source gives. It may be right.
- **Our own pronunciation, between slashes, may stand at the end of each line.** Then leave out
  `ipa` when ours is right, so that `{"n": 6}` is a whole answer, and write it only when most
  Americans say it otherwise. When the lines have none, always write the pronunciation.

The categories, with the code you write for each: Word `word` (an ordinary word), Name `name` (a
surname or a given name), Place `place`, Person `person`, Brand `brand` (a company, a product, an
app), Organization `organization` (a team, a school, a band, an agency), Fiction `fiction`,
Myth / Religion `myth`, Title `title` (a film, a show, a book, a game, a song), Medicine `medicine`,
Science `science` (a species, a chemical, a disease, a part of the body, a thing in the sky),
Language / People `language`.

## The answers

Write one line for each line you are given. Most need only the pronunciation: then write the line's
number, a bar, and the IPA, and nothing else. When something is wrong or missing, write a JSON object
instead:

```
1|ˈlɛtəs
2|wəˈnætʃi
{"n": 3, "ipa": "kwəˈtʃɑn", "fix": {"kind": "language"}}
4|luˈpitə
5|ˈvæskɛz
6|ˈvɔɪtʃɛk
```

- The number, `n` in an object: the line's. Every line has an answer.
- The pronunciation, `ipa` in an object: one, the most common one in America, of the spelling as the meaning means
  it: a person's name as the person says it, a town as the people there say it, a fictional name as
  its author or its film says it, a brand as its company says it. Of a little word such as *to* or
  *for*, the full form, said alone. Of a name you have never heard, the
  way an American would most likely read it.
  **Of a name `from around the world`** write something else: not what most Americans say, but the
  nearest an American can come to it. Think first how the name's own speakers say it, then write
  that in American sounds, as a careful American newsreader who has just heard one of them say the
  name would say it on the air. Work from the sounds and not from the spelling: *Jan* is jɑn. Use the
  nearest English sound for one that English lacks, break up a group of consonants that no English
  word has, keep the stress of the original (where its language has none, stress the syllable
  Americans do), and weaken unstressed vowels as Americans do: ə for most of them, oʊ at the end of
  a word. Only an English name is said as in English.
- `fix`: only for a mistake, one object with one or more of:
  - `kind`: the code of the right category, when the line's is plainly wrong;
  - `detail`: a right description, when the line's is about something else or untrue; at most 60
    characters, such as "Town in Italy". Never describe a person;
  - `series`: the right series of a fictional name; always give it with `"kind": "fiction"`;
  - `gone`: `true`, alone, when the spelling does not mean this at all.
- `add`: a list of at most two meanings that most readers would look for and that the line lacks:
  `{"kind": "word", "detail": "love, in Spanish", "ipa": "ɑˈmɔɹ"}`. Very rare. Each has a `kind`, a
  `detail` of at most 60 characters (for `fiction` a `series` instead), and an `ipa`. Never add a
  person, a rare meaning, or one that the line already covers.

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
code fence, no comment, and in an object no field that is not named above. Leave out every field that
has nothing to say. Name no maker of an AI and no AI model as the source of anything.
