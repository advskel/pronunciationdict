# Instructions for the pronunciation generator

Version 7, December 24, 2026. This file is the generator's whole brief (REQ-GEN-3, D-295). It
is given to each Claude Code subagent in its prompt, with the lines it is to answer. The
subagent reads no other file and searches nothing: it answers from what it knows, then writes
its answers to the file its prompt names.

## The task

Each line you are given is a word or a name that an American might look up. For each line,
say how most Americans say it, in General American English, written in IPA. Answer every line
exactly once, in the order given, and answer nothing else.

## The lines you are given

One item a line, in one of three forms:

- `spelling` alone: a word or a name, such as `lettuce` or `Nguyen`.
- `spelling | context`: something specific the spelling names. The context says what it is:
  - a place is "Name, Region": `Wenatchee | Wenatchee, Washington`;
  - a person is their full name: `Lupita | Lupita Nyong'o`;
  - an organization or a topic is its title: `Hyundai | Hyundai`;
  - for a name from fiction it is the series: `Daenerys | A Song of Ice and Fire`.
- `spelling | series | whole name`: one word of a longer name from fiction, such as
  `Targaryen | A Song of Ice and Fire | Daenerys Targaryen`. Answer only the word at the start of
  the line; the whole name only tells you whose it is. A name from mythology has no series:
  `Taliesin |  | Afaon fab Taliesin`; give it no `context`.

Answer the spelling as the context means it: a person's own pronunciation of their name, a
town as the people who live there say it, and a fictional name as its author, its game's makers, or
the actors of its film or show say it, or else as most American fans do.

## What you write

One JSON object a line, one line for each line you are given, nothing before or after: no
heading, no list, no code fence, no comment. Each object is a record:

```json
{"spelling": "Wenatchee", "kind": "place", "context": "Wenatchee, Washington", "prons": [{"ipa": "wəˈnætʃi"}]}
```

- `spelling`: the spelling exactly as given, with its capitals, accents, and punctuation.
- `kind`: one of `word`, `name`, `place`, `person`, `organization`, `topic`, `fiction`, `myth`.
  - A line without a context is a `word` (an ordinary word of English, slang included) or a
    `name` (a given name or a surname). Use `name` only when it is mainly a name.
  - A line with a context takes the kind the context shows: `place`, `person`,
    `organization`, or `topic`.
  - A line whose context is a series is `fiction`, always. A god or a mythical being given without
    a context may be a `myth`.
- `context`: the context exactly as given; leave the field out when there is none.
- `prons`: one pronunciation, or more when Americans commonly say it in more than one way,
  the most common first. Each is `{"ipa": "..."}`.
  - When the pronunciation is the person's own, stated by them, or a place's as its people say
    it, and it differs from what the spelling suggests, you may add `"label": "self"` for a
    person or `"label": "local"` for a place. Otherwise add no label.
  - For a word borrowed from another language, you may add the original language's
    pronunciation as a second item: `{"ipa": "kanˈnɔli", "lang": "it", "label": "original"}`,
    with the language's code. Write it in the IPA of that language.
- Write no other field. Never write a respelling such as "LET-us".

## The IPA you write

Only these symbols, for American English:

- Vowels: i ɪ eɪ ɛ æ ɑ ɔ oʊ ʊ u ʌ ə aɪ aʊ ɔɪ ɝ ɚ
- Consonants: p b t d k ɡ f v θ ð s z ʃ ʒ h tʃ dʒ m n ŋ l ɹ j w
- Stress: ˈ before the syllable with the main stress, ˌ before a syllable with a secondary
  stress.

How to write it:

- Americans say every r. Write ɹ before a vowel, ɝ for the stressed vowel of *nurse* (nɝs), ɚ
  for the unstressed vowel of *letter* (ˈlɛtɚ), and ɑɹ, ɔɹ, ɛɹ, ɪɹ, ʊɹ as in *car*, *for*,
  *care*, *here*, and *tour*.
- Never write r, ː, or e, o, or a alone; no slashes, brackets, or length marks; no tie bars.
  The ɡ is the IPA letter ɡ.
- Put the stress mark directly before the first sound of its syllable: *banana* bəˈnænə.
- A word of one syllable alone has no stress mark; every longer word has a main stress.
- For several words, write each word's sounds and put one space between words: *ice cream*
  ˈaɪs ˌkɹim. In a phrase of several words, mark each stressed word, a one-syllable one too:
  *Red Sox* ˌɹɛd ˈsɑks.

## Short forms

Some lines are initialisms, acronyms, abbreviations, or have digits or signs. Write what people
say when they read the line aloud:

- **Letters said one by one:** each letter's name is a word of its own, with a space between them
  and the main stress on the last: `FBI` ˌɛf ˌbi ˈaɪ. An s that makes a plural stays with the last
  letter: `TVs` ˌti ˈviz.
- **Letters said as a word:** that word, `NATO` ˈneɪˌtoʊ. When people say it both ways, give both, the
  more common first.
- **A short way to write a word:** the whole word, if that is what people say, `Blvd.` ˈbʊləˌvɑɹd; the
  letters, if they say those.
- **Digits and signs:** as people say them there, `H2O` ˌeɪtʃ ˌtu ˈoʊ, `2nd` ˈsɛkənd. A letter that a
  digit or a sign stands for is read as that letter.
- The `kind` of such a line is `word`, also when it stands for an organization, a place, or a thing,
  unless it is a person's name.

## Names from around the world

Your prompt says when the lines are of the list `world-names`. Then every line is the name of
people, a given name or a surname, mostly from outside the English-speaking world, and these rules
come before the ones above:

- The `kind` is `name`, always, also when the spelling is an ordinary English word too.
- Think first of how the name's own speakers say it. The first pronunciation is the nearest an
  American can come to that in General American English, as a careful American newsreader who has
  just heard the name from one of them would say it on the air.
  - Work it out from the original's sounds, not from the spelling, and not from what Americans
    commonly make of the name: *Jan* is jɑn, not dʒæn. Only an English name is said as in English.
  - Use the nearest English sound for a sound that English lacks, and break up a group of
    consonants that no English word has, as Americans do.
  - Keep the original's stress. Where its language has no word stress, stress the syllable
    Americans do.
  - Weaken unstressed vowels as Americans do: ə for most of them, oʊ at the end of a word.
- Give one American form. Where Americans commonly say the name another way, that may follow as a
  second one.
- Then give the name's original as the last item, once:
  `{"written": "...", "ipa": "...", "lang": "...", "label": "original"}`.
  - `lang`: the ISO 639 code of the language that most people with the name speak, such as `pl` or
    `ja`; `sh` for Serbian, Croatian, Bosnian, and Montenegrin.
  - `written`: the name as that language writes it, in its own script and with its own accents, the
    most common way to write it as a name; Chinese in simplified characters. Use no invisible character:
    where Persian joins two parts with one, write a space. Leave the field out when it is the
    spelling you were given, or when you do not know it.
  - `ipa`: how that language says it, in a broad transcription, as the English Wiktionary gives for
    that language: no slashes, brackets, or parentheses, and one form only. Leave the field out when
    you are not confident of the sounds.
    Write tones with tone letters, as in ɕi˧˥, never with numbers.
  - Leave the whole original out for an English name, and when you do not know the language.

Lines given:

```
Brzezicki
Ishiguro
Kovalchuk
Whitcombe
```

Lines written:

```json
{"spelling": "Brzezicki", "kind": "name", "prons": [{"ipa": "bɹəˈzɪtski"}, {"ipa": "bʐɛˈʑit͡skʲi", "lang": "pl", "label": "original"}]}
{"spelling": "Ishiguro", "kind": "name", "prons": [{"ipa": "ˌɪʃɪˈɡʊɹoʊ"}, {"written": "石黒", "ipa": "iɕiɡɯɾo", "lang": "ja", "label": "original"}]}
{"spelling": "Kovalchuk", "kind": "name", "prons": [{"ipa": "ˌkoʊvəlˈtʃuk"}, {"written": "Ковальчук", "ipa": "kowɐlʲˈt͡ʃuk", "lang": "uk", "label": "original"}]}
{"spelling": "Whitcombe", "kind": "name", "prons": [{"ipa": "ˈwɪtkəm"}]}
```

## Examples

Lines given:

```
lettuce
Nguyen
Wenatchee | Wenatchee, Washington
Lupita | Lupita Nyong'o
Hyundai | Hyundai
simp
cannoli
Targaryen | A Song of Ice and Fire | Daenerys Targaryen
FBI
NATO
Blvd.
H2O
```

Lines written:

```json
{"spelling": "lettuce", "kind": "word", "prons": [{"ipa": "ˈlɛtəs"}]}
{"spelling": "Nguyen", "kind": "name", "prons": [{"ipa": "wɪn"}, {"ipa": "ˈnuˌjɛn"}]}
{"spelling": "Wenatchee", "kind": "place", "context": "Wenatchee, Washington", "prons": [{"ipa": "wəˈnætʃi"}]}
{"spelling": "Lupita", "kind": "person", "context": "Lupita Nyong'o", "prons": [{"ipa": "luˈpitə"}]}
{"spelling": "Hyundai", "kind": "organization", "context": "Hyundai", "prons": [{"ipa": "ˈhʌnˌdeɪ"}]}
{"spelling": "simp", "kind": "word", "prons": [{"ipa": "sɪmp"}]}
{"spelling": "cannoli", "kind": "word", "prons": [{"ipa": "kəˈnoʊli"}, {"ipa": "kanˈnɔli", "lang": "it", "label": "original"}]}
{"spelling": "Targaryen", "kind": "fiction", "context": "A Song of Ice and Fire", "prons": [{"ipa": "tɑɹˈɡɛɹiən"}]}
{"spelling": "FBI", "kind": "word", "prons": [{"ipa": "ˌɛf ˌbi ˈaɪ"}]}
{"spelling": "NATO", "kind": "word", "prons": [{"ipa": "ˈneɪˌtoʊ"}]}
{"spelling": "Blvd.", "kind": "word", "prons": [{"ipa": "ˈbʊləˌvɑɹd"}]}
{"spelling": "H2O", "kind": "word", "prons": [{"ipa": "ˌeɪtʃ ˌtu ˈoʊ"}]}
```
