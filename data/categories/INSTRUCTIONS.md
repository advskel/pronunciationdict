# Instructions for sorting entries into categories

Version 4, December 21, 2026. This file is the whole brief (REQ-CAT-6, D-399). It is given to each
Claude Code subagent in its prompt, with the lines it is to answer. The subagent reads no other
file and searches nothing: it answers from what it knows, then writes its answers to the files its
prompt names.

## The task

A pronunciation dictionary for Americans shows, under each spelling, what the spelling names:
"Germany: Place", "Läderach: Brand". Each line you are given is a spelling, or one article, whose
category nobody has decided. Say what it names. You never write a pronunciation.

## The twelve categories

| `kind` | What it is for |
|---|---|
| `word` | An ordinary word of English, slang, foreign words used in English, food and drink, everyday animals and plants, adjectives such as *Jeffersonian*, abbreviations and terms that fit nothing below |
| `name` | A given name or a surname, a family, or a noble title (*Duke of Gloucester*) |
| `place` | A country, state, city, river, building, or other place, real ones only |
| `person` | One real person known by this very spelling: *Mozart*, *Beyoncé* |
| `brand` | A company, product, shop, app, website, or software |
| `organization` | A team, school, band, agency, party, or church |
| `fiction` | A character, creature, place, or thing of a story or a game, with its series |
| `myth` | A god, a mythical or legendary figure or creature (King Arthur's knights, Robin Hood, the heroes of the Iliad), a religion, a figure or thing of a religion or its scripture |
| `title` | A film, show, book, play, game, song, album, painting, or magazine, or a series of them |
| `medicine` | A drug, by its brand or its ingredient |
| `science` | A species or genus by its scientific name, an asteroid or star, a chemical compound, a disease, a technical term few people outside its science know |
| `language` | A language, a people, or a nationality: *Cherokee*, *Bosnians*; the people of a city are a `word` |

## Lines that start a spelling

`number | spelling | sounds | what the dictionary has already`

```
1 | Germany | 1 ˈdʒɝməni | name (surname and given name)
2 | polish | 1 ˈpɑlɪʃ, 2 ˈpoʊlɪʃ | word; name (surname)
3 | nyquil | 1 ˈnaɪkwɪl |
4 | gazebos | 1 ɡəˈziboʊz |
5 | Lima | 1 ˈlimə, 2 ˈlaɪmə | word; place: Lima (Capital of Peru); place: Lima, Ohio (City in Ohio)
6 | mozart | 1 ˈmoʊtsɑɹt | person: Wolfgang Amadeus Mozart (Austrian composer (1756–1791))
7 | Zelda | 1 ˈzɛldə | name (given name)
```

Write one JSON object for each line:

```json
{"n": 1, "spelling": "Germany", "meanings": [{"kind": "place", "detail": "Country in Europe"}, {"kind": "name"}]}
{"n": 2, "spelling": "polish", "meanings": [{"kind": "word"}, {"kind": "language", "spelling": "Polish", "sound": 2, "detail": "Language and people of Poland"}, {"kind": "name", "spelling": "Polish", "sound": 2}]}
{"n": 3, "spelling": "NyQuil", "meanings": [{"kind": "medicine", "detail": "Cold and flu medicine"}]}
{"n": 4, "spelling": "gazebos", "meanings": [{"kind": "word"}]}
{"n": 5, "spelling": "Lima", "meanings": [{"kind": "place"}, {"kind": "word", "spelling": "lima", "sound": 2}]}
{"n": 6, "spelling": "Mozart", "meanings": [{"kind": "person"}, {"kind": "name"}]}
{"n": 7, "spelling": "Zelda", "meanings": [{"kind": "fiction", "series": "The Legend of Zelda", "detail": "Princess of Hyrule"}, {"kind": "name"}]}
```

- `n`: the line's number.
- `spelling`: the same letters, with the capitals its main meaning is written with: *nyquil* is
  `NyQuil`, *texas* is `Texas`, *gazebos* stays small. Change nothing but capitals: keep every
  accent, apostrophe, hyphen, and misspelling.
- `meanings`: one to four, the one most Americans would mean first, each of another category: of two
  places, the better known. Give only what the spelling is well known for. Most lines have one. Do not add `name` because somebody somewhere has it as a
  surname, unless the dictionary already lists it as a name or it is a common one.
  - A country, a state, a big city, or a famous company comes before a surname that is spelled the
    same: *Germany*, *Boston*, *Ford*.
  - A common word stays first although a company uses it: *apple* is a `word`, then a `brand`
    (with `"spelling": "Apple"`).
- `detail`: a short description of the meaning, such as "Country in Europe" or "Swiss chocolate
  maker": 60 characters at most, a capital first, no period at the end. Give it for every kind
  except `word`, `name`, and `person`, which never have one. Write nothing about a person. Leave it
  out when you are not sure of it, and when the dictionary already has an entry for that same
  thing, as for Lima, Peru above.
- `series`: for `fiction` only, and always for it: the series, game, book, show, or film it comes
  from, by its usual English title (*Pokémon*, *Harry Potter*, *Star Wars*, *Marvel Comics*, *DC
  Comics*, *Dungeons & Dragons*, *Magic: The Gathering*, *Middle-earth* for Tolkien's books, *A Song
  of Ice and Fire* for Westeros, *The Simpsons*).
- `sound`: the number of the sound the meaning has, when it is not 1.
- `spelling` inside a meaning: only when that meaning has other capitals than the line's `spelling`.

If you do not know a spelling: small letters that look like an English word are a `word`; one that
looks like a surname is a `name`; for anything else choose the likeliest and leave `detail` out.
Sort a misspelling as the thing it is a misspelling of.

## Lines that start an article

`number | spelling | title of the article | its short description`

```
1 | Pikachu | Pikachu | Pokémon species
2 | Polyptoton | Polyptoton | Stylistic device
3 | Fourier | Fourier transform | Mathematical transform
4 | Peking | Peking Road | Road in Tsim Sha Tsui, Kowloon, Hong Kong
```

Write one JSON object for each line, with one kind:

```json
{"n": 1, "kind": "fiction", "series": "Pokémon"}
{"n": 2, "kind": "word", "spelling": "polyptoton"}
{"n": 3, "kind": "science"}
{"n": 4, "kind": "place"}
```

The kind is that of the thing the article is about. `series` is given for `fiction`, and only for
it. An ordinary concept, custom, garment, dish, tool, or term is a `word`.

An article's title begins with a capital, whatever it is about. When the spelling is not written
with these capitals in the middle of a sentence, give `spelling`, the same letters as it is
written there: *Polyptoton* is `polyptoton`, *Timbales* is `timbales`. Leave it out for a name, a
place, a brand, and anything else that keeps its capitals.

## What you write

One JSON object a line, one for each line you are given, in order, nothing before or after: no
heading, no code fence, no comment, and no field that is not named above.
