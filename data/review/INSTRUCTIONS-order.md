# Instructions for the review of spellings with several meanings or sounds

Version 4, December 23, 2026. This file is the whole brief (REQ-REV-6, D-433). It is given to each
Claude Code subagent in its prompt, with the lines it is to answer. The subagent reads no other
file and searches nothing: it answers from what it knows, then writes its answers to the files its
prompt names.

## The task

A pronunciation dictionary for Americans answers a spelling with a card for each way to say it, and
says what each card is: a word, a name, a place, a person. Someone who types *koch* should first see
what most Americans mean by it, said as most Americans say it. Each line is one spelling with
everything our dictionary has for it, **shuffled**: the numbers and letters say nothing of what
comes first today. For each line, say:

1. which meaning comes first;
2. which sound comes first in a meaning that has several;
3. what is wrong, if anything is.

Change only what is wrong. Another good wording, a finer category, or a detail you would have
added is not a mistake. When you are not sure, leave it as it is: a second reviewer sees every
change you propose, and a wrong one costs more than a missed one.

## The lines

`number | spelling | sounds | meaning | meaning | ...`

```
1 | koch | sounds: a /ˈkɑtʃ/, b /ˈkoʊk/, c /kɔk/ | 1 Person · Ed Koch · American politician (a) | 2 Name · surname (a, b, c)
2 | object | sounds: a /əbˈdʒɛkt/, b /ˈɑbdʒɛkt/ | 1 Word · verb (a) | 2 Word · noun (b) | defined as noun: a thing that can be seen or touched; the aim of an action. verb: to disagree with something
3 | mercury | sounds: a /ˈmɝkjɚi/ | 1 Medicine · Mercury (planet) · First planet from the Sun (a) | 2 Word · Chemical element with the symbol Hg (a) | 3 Myth / Religion · Roman god of commerce (AI) (a)
4 | amor | sounds: a /ˈeɪmɔɹ/, b /ɑˈmɔɹ/ | 1 Name · surname (a, b)
5 | cant | sounds: a /ˈkænt/ | 1 Word · can't (a) | 2 Word · insincere talk (AI) (a)
```

- The spelling stands as people type it: often in small letters, and without the accent, apostrophe,
  hyphen, period, or space that a meaning may have. Such a meaning gives its own spelling after its
  category, as *can't* does above. Judge what people look for who type the line's own letters:
  nearly everyone who types *resign* means to quit, not to *re-sign*.
- After `sounds:` stands each American sound with its letter.
- Each meaning has its number, its category, then what tells it from the others: its part of speech,
  the full name of the person, place, or thing, the series a fictional name comes from, or a
  description. Its sounds' letters stand in parentheses at the end, in no order.
- `(AI)` marks a description that no source gives. It may be right.
- `and 5 more` at the end: meanings that the line leaves out, all less important.
- `defined as`: what a dictionary says of the word, by part of speech.

The categories, with the code you write for each: Word `word` (an ordinary word), Name `name` (a
surname or a given name), Place `place`, Person `person`, Brand `brand` (a company, a product, an
app), Organization `organization` (a team, a school, a band, an agency), Fiction `fiction`,
Myth / Religion `myth`, Title `title` (a film, a show, a book, a game, a song), Medicine `medicine`,
Science `science` (a species, a chemical, a disease, a part of the body, a thing in the sky),
Language / People `language`.

## The answers

Write one JSON object for each line:

```json
{"n": 1, "order": [2, 1], "say": {"2": "b"}}
{"n": 2, "order": [2, 1], "use": {"1": "to disagree", "2": "a thing"}}
{"n": 3, "order": [2, 1, 3], "fix": [{"m": 1, "kind": "science"}]}
{"n": 4, "say": {"1": "a"}, "add": [{"kind": "word", "detail": "love, in Spanish", "ipa": "ɑˈmɔɹ"}]}
{"n": 5, "order": [1, 2]}
```

- `n`: the line's number. Every line has an answer.
- `order`: the numbers of one to three meanings, **the one most Americans mean first when they look
  the spelling up**. Name as many as you are sure of; the others follow as they are. Leave it out
  when the line has one meaning, or when you cannot tell at all.
  - An ordinary word comes before a name, and before a place or a thing that few know. A word that
    few use comes after what people do look for.
  - **What is general comes before its examples.** A plain name (`Name · surname`) comes before the
    people and the characters who have it, and they follow, the best known first: the name *Frey*,
    then Glenn Frey, then James Frey. That a person is famous is no reason to change this: *Ali* and
    *Chavez* are names first, though many think of Muhammad Ali and Cesar Chavez.
  - You may make an exception, rarely: put a person or a character first when the spelling means
    hardly anything else to Americans, as *Shakira* does; or when that person says the name in
    another way than people with the name do, and it is the way people look for.
  - A place or a brand is no example of a name. One that most Americans mean comes before the name;
    any other comes after it. Of several places, the best known first.
- `say`: for a meaning with two sounds or more, the letter of the sound that most Americans use for
  it. Any letter of the line will do: when a meaning has a sound that belongs to another meaning,
  give the letter of the right one, though the meaning has only one sound. Judge a person by how the
  person says it, and a place by how the people there do. Of a little word such as *to* or *for*,
  choose the full form, said alone, not the weak one. Leave out a meaning you do not know.
- `fix`: only for a mistake. `m` is the meaning's number, with one or more of:
  - `kind`: the code of the right category, when the line's is plainly wrong;
  - `detail`: a right description, when the line's is about something else or untrue; at most 60
    characters, such as "Town in Italy". Never describe a person;
  - `series`: the right series of a fictional name; always give it with `"kind": "fiction"`;
  - `gone`: `true`, alone, when the spelling does not mean this at all.
- `add`: at most two meanings that most readers would look for and that the line lacks. Rare. Each
  has a `kind`, a `detail` of at most 60 characters (for `fiction` a `series` instead), and an
  `ipa`. Never add a person, a rare meaning, or one that a listed meaning already covers.
- `doubt`: a list of the letters of sounds that no American would use for this spelling. An unusual
  or old-fashioned sound is not doubtful.
- `use`: for a word listed more than once, each time with its part of speech. For **each** such
  meaning that has no description, a few words, at most 30 characters, that tell this use from
  the others, taken from the definitions: "where someone lives", "to speak to". No parentheses, not
  the word itself, no two alike, and not only the part of speech. A "past tense" needs none, unless
  two of the word's uses are past tenses: *skied* of skiing, and *skied* of hitting a ball high.

## The IPA you write

Only these symbols, for American English:

- Vowels: i ɪ eɪ ɛ æ ɑ ɔ oʊ ʊ u ʌ ə aɪ aʊ ɔɪ ɝ ɚ
- Consonants: p b t d k ɡ f v θ ð s z ʃ ʒ h tʃ dʒ m n ŋ l ɹ j w
- ˈ directly before the first sound of the syllable with the main stress, ˌ before one with a
  secondary stress. A word of one syllable has no mark; every longer word has a main stress.
- Americans say every r: ɹ before a vowel, ɝ as in *nurse* (nɝs), ɚ as in *letter* (ˈlɛtɚ), and ɑɹ,
  ɔɹ, ɛɹ, ɪɹ, ʊɹ as in *car*, *for*, *care*, *here*, and *tour*.
- Never r, ː, or e, o, a alone; no slashes, brackets, or tie bars. The ɡ is the IPA letter ɡ.

## What you write

One JSON object a line, one for each line you are given, in order, nothing before or after: no
heading, no code fence, no comment, and no field that is not named above. Leave out every field that
has nothing to say. Name no maker of an AI and no AI model as the source of anything.
