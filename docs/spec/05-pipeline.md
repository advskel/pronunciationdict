# 05 — The data pipeline

`PronouncePipeline` is a Swift command-line tool, `pronounce-pipeline`,
run on a Mac from the repository root. It turns the sources into the
dictionary file. It is never linked into the app. Its only third-party
packages are GRDB (through `PronounceStore`), swift-argument-parser, and
SwiftSoup (D-26).

## 1. Commands (REQ-PIPE)

| Command | What it does |
|---|---|
| `fetch [source]` | Downloads each source into `data/raw/<source>/` and checks it against the manifest. A file that already matches is not downloaded again. A snapshot that cannot be downloaded again (Wikipedia's crawl, and M1's VOA and Say How? archives) is never downloaded: a missing one is restored from iCloud Drive (D-155, D-170). |
| `import <source>` | Converts one source into records (`04` §2) in `data/work/<source>.jsonl`, with a log of rejected rows. |
| `build` | Imports every source, merges, writes `App/Resources/dictionary.sqlite`, and writes the report. |
| `fixture` | Builds the fixture dictionary from the fixture records, lists, and manifest in git (D-119, D-123). |
| `report` | Prints the report of the last build. |
| `gaps` | Lists the words the dictionary lacks, for bulk generation (`08` §2). |
| `check-generated <file>` | Checks one chunk of AI answers (`08` §2). |
| `evaluate` | Scores answers against the test set (`08` §3). |

| ID | Rule |
|---|---|
| REQ-PIPE-1 | Only `fetch` uses the network. Every other command works offline from `data/raw/` and git. |
| REQ-PIPE-2 | A build is deterministic: the same inputs give the same dictionary bytes with the same SQLite version (REQ-DB-7, D-94). |
| REQ-PIPE-3 | A command exits with a non-zero status and a plain message when it fails. It never writes a partial dictionary: the file is built beside the target and moved into place at the end. |
| REQ-PIPE-4 | Shared logic comes from `PronounceKit` and `PronounceStore`. The pipeline has no folding, IPA, or schema code of its own. |

## 2. Sources and the manifest (REQ-SRC)

| ID | Rule |
|---|---|
| REQ-SRC-1 | `data/sources.json`, in git, lists every source: its code (P-SRC), URLs, version (a commit, a dump date, or a retrieval date), the SHA-256 of each file, its license, and its credit line. It also lists each list the pipeline reads (the name lists, the word frequency list, and the report's test lists, D-116), and, once they have lines, the override list and the AI answers, which are kept in git and have no files to fetch (D-117). At its top is the manifest's `date` (YYYY-MM-DD), changed whenever the manifest, the override list, or the drop list (REQ-MRG-10) changes, which the dictionary's `data_version` copies (D-97, D-183, D-188). |
| REQ-SRC-2 | `data/raw/` is not in git. For a web source, the saved snapshot is the pinned input, so the owner keeps the snapshots of every released dictionary. They are kept in iCloud Drive, in the folder `pronunciation-dict/snapshots`, one compressed archive for each snapshot (D-66). |
| REQ-SRC-3 | A source whose license is unconfirmed is not imported. GovTrack is not a source (D-25). WikiPron is not a source: its tables carry no stress marks. Wikidata is not a source: it has under a thousand English pronunciations. |
| REQ-SRC-4 | Web requests identify the tool. The Wikipedia fetch sends one request at a time, in batches of 50 titles, with `maxlag=5`, gzip, and a User-Agent that names the tool and gives the owner's contact address, as Wikimedia's policy requires. |

Besides the pronunciation sources, the pipeline fetches four lists that
carry no pronunciations: the 2020 Census's last names and first names
(to tell names from words, and for popularity; D-96), a word frequency
list, wordfreq's English list (for popularity; D-115), and a list of US
place names (for `gaps`). It also fetches the report's test lists, used
only for the coverage table (D-116).

## 3. Importers (REQ-IMP)

One importer per source, in `Sources/PronouncePipeline/Importers/`.

| ID | Rule |
|---|---|
| REQ-IMP-1 | An importer emits records whose `en-US` pronunciations are already valid (`03` §2), converted with the reader for its notation (`03` §3). It never emits a respelling. |
| REQ-IMP-2 | A row an importer cannot convert is rejected, logged with its reason, and counted. An importer never guesses. An invalid line in the override list fails the build instead. |
| REQ-IMP-3 | An importer reads only its own folder under `data/raw/`. |
| REQ-IMP-4 | **Which part is pronounced.** When a source pronounces only part of a name, the importer finds the part. The candidates are the whole name and each single word of it, and each part of a word with hyphens or dashes (D-165); for Say How? and VOA, a surname of several words (the part before the comma) is also one candidate, in its place in the name (D-176). A candidate fits when its first letters, folded as a search key is (REQ-KEY-1), begin as table 3.1 says the pronunciation's first sound can, the first sound being the first phoneme of its American reading, and its count of vowel-letter groups (runs of a, e, i, o, u, and y) is within one of the pronunciation's syllable count. The whole name wins if it fits and has no more words, counted between spaces, than the pronunciation (D-169). Otherwise, a pronunciation of one word takes the last word that fits, and a pronunciation of several words takes as many words of the name, in order, each fitting its own word of the pronunciation, chosen from the last back (D-165). If nothing fits, the row is rejected. When a source gives several names before the pronunciation, as Wikipedia's bold terms, they are tried from the nearest back, and the first that gives a fit wins. A pronunciation with optional parts fits when one of its readings does, and all its readings go to the part found (D-165). |
| REQ-IMP-5 | **Words and names.** A source that is not case-aware (P-SRC) cannot tell *polish* from *Polish*. Its row becomes a `name` if a case-aware source has that spelling only as a name, or if the spelling is in the surname or given-name list and no case-aware source has it as a word. Otherwise it becomes a `word`. When both a `word` and a `name` entry exist, the row's pronunciation joins each one that already has an equal pronunciation (REQ-MRG-2), or the `word` entry if neither has. The importer of such a source writes the kind `word` and the spelling in small letters, and the merge decides again (D-101). A row that AmEPD marks as a person's name is a `name` and is not decided again (D-99). The decision uses only the case-aware records, Misaki gold's and Moby's names among them only once the name lists have confirmed them (D-131, D-180) and Wiktionary's proper nouns only once the name lists or Wiktionary's own given names and surnames have (D-144), AmEPD's person-name rows, and the name lists; a Wiktionary headword without a pronunciation is not evidence (D-145): an entry exists here only if one of those makes it, never a row this rule decides, and when both exist each of the row's pronunciations is placed on its own (D-114). A spelling is looked up in a name list by its search key (REQ-KEY-1), except that a possessive (ending in 's or s'), a clipped word (starting or ending with an apostrophe), or a spelling with a period is never found; the same lookup gives a name's detail (REQ-ENT-6) and popularity (REQ-IDX-2) (D-108). |

**Table 3.1. Letters that can begin each sound** (REQ-IMP-4, D-165).
A candidate fits a first sound when its folded letters begin with one
of that sound's entries. Every vowel can also begin with h before one of
its letters (*honest*, *heir*).

| Sound | Letters | Sound | Letters | Sound | Letters |
|---|---|---|---|---|---|
| p | p | ʃ | s, ch, x | i | e, i, y, ae, oe |
| b | b | ʒ | z, j, g | ɪ | i, e, y |
| t | t, pt | h | h, j, g, x, wh | eɪ | a, e |
| d | d | tʃ | ch, ce, ci, cz, tch, q | ɛ | e, a |
| k | k, c, q | dʒ | j, g, dj, dzh | æ | a |
| ɡ | g | m | m | ɑ | a, o |
| f | f, ph | n | n, kn, gn, mn, pn | ɔ | o, a |
| v | v, w | ŋ | n | oʊ | o, au, eau |
| θ | th | l | l | ʊ, u, ʌ | u, o |
| ð | th | ɹ | r, wr | ə, ɚ | a, e, i, o, u, y |
| s | s, ce, ci, cy, ps, ts | j | y, j, u, eu, ew | aɪ | i, y, e, a |
| z | z, x, cz | w | w, o, u, j, hu (D-175) | aʊ | a, o |
| | | | | ɔɪ | o |
| | | | | ɝ | e, i, u, o, y |

| Source | Input | Rules |
|---|---|---|
| `override` | `data/overrides.jsonl` | Records as written. Every line is hand-checked (D-182), and its pronunciations' sources are kept in `data/overrides-sources.tsv`. A town is a `place` with the context "<Town>, Massachusetts", labeled `local` (D-184). Its manifest entry's version is the date that it or the drop list (REQ-MRG-10) last changed (D-183, D-188). |
| `wikipedia` | The lead section of each article that uses `{{IPAc-en}}` (51,212 on December 15, 2026), through the API (D-24), kept as one compressed snapshot file (D-155) | Reads each `{{IPAc-en}}` (`03` §3.4) and each English `{{IPA}}` (`03` §3.1) in the lead, footnotes and infobox fields included: language `en` or `en-US`, or another English region when labeled local; other languages are not read (D-162). Each variant of a template is its own pronunciation, and a partial one is skipped (D-161). A "locally" label (`local`, `localpron`, or `label=locally`) gives the label `local` (D-162); a template marked British only (`uk`, `uklang`, `ukalso`, or `alsouk`, without `us`) is skipped, as is an `{{IPA}}` with any other free-text label. The spelling is the bolded term before the template, or the lead's first one for a template in an infobox field, narrowed by REQ-IMP-4 (D-165, D-166). The kind comes from the lead's first infobox by table 3.2; without one that gives a kind, a title ending "(surname)", "(given name)", or "(name)" is a `name`, a title of the form "X, Y" is a `place`, or a `person` when its second part names a peerage, and anything else is a `topic`; a disambiguation page is skipped (D-167). The context is the article title and the detail is its short description (the page's `wikibase-shortdesc`), except that a `name` has neither (D-157, D-160). Every record's `ref` is the article title (D-158). |
| `sayhow` | One web page of 11,605 list items, each "Last, First (respelling)", from M1's snapshot `sayhow-2026-12-12.tar.gz` (D-170) | Key of `03` §3.6. Kind `person`; the name and its context "First Last" as D-176 says; spelling by REQ-IMP-4. |
| `voa` | 6,986 entry pages, each with a name, a respelling, and usually a region, from M1's snapshot `voa-2026-12-12.tar.gz` (D-170) | Key of `03` §3.6. Only the entry pages are read (D-177). A word in capitals only takes the capitals of D-171. A name written "SURNAME, GIVEN" is a `person`; a name without a comma is a `person` when it has two or three words, and a `topic` otherwise (D-172). The name and its context as D-176 says; spelling by REQ-IMP-4. The region is the detail. |
| `misaki_gold`, `misaki_silver` | `us_gold.json` (90,201 keys) and `us_silver.json` (93,361 keys) | A value is a string or an object keyed by tag. Null values are skipped. Tags map to P-ENT-3: NOUN, VERB, ADJ, ADV as named; VBD `past`; VBN `past participle`; VBP `present`; DT `determiner`; None `stressed`; DEFAULT no tag. A tagged value that reads as the same pronunciation as the `DEFAULT` value adds no tag (D-103). In gold, a key that starts with a capital and has a small letter is a `name`, unless a capital, an apostrophe, and a small letter start it (*I'm*, *A's*); a key in capitals only, or a single capital letter, is a `word` (D-102, D-131). The merge keeps a gold `name` only when a Census name list has its spelling, looked up as REQ-IMP-5 says, and otherwise makes it a `word` with its capitals, before it decides any other source's rows (D-131): an importer reads only its own folder (REQ-IMP-3). |
| `wiktionary` | The kaikki.org extract of the English Wiktionary (one JSON object per line, about 2.9 GB compressed; the dump of October 1, 2026, D-139), entries with `lang_code` "en" | Reads `sounds[].ipa` written between slashes (`03` §3.1). Takes pronunciations tagged US or General American; where an entry has none, takes its untagged ones that carry no note; never takes one tagged only for another accent, a US region's included, nor one marked obsolete, archaic, dated, Early Modern English, proscribed, nonstandard, dialectal, regional, humorous, or hypercorrect, or given as a letter's sound (A-7, D-140). An optional (ɹ) after a vowel is ɹ, and a pronunciation with əʊ, or with no r sound where its spelling has an r after a vowel, is refused (D-141). Parts of speech give tags only where a word's pronunciations differ by part of speech, mapped to P-ENT-3 as D-142 says, with Wiktionary's "past" and "present" marks; affix entries are skipped. A proper noun ("name") is a `name` when a Census list has its spelling or Wiktionary gives it as a given name or surname, and otherwise a `word` with its capitals (D-144). For a borrowed word, a "borrowed from" link in its first or only etymology to a source word of the same spelling or romanization gives the original-language pronunciation: the first one the source word's own entry in the same file lists (A-8, D-148, D-149). |
| `amepd` | The file `cmudict` (129,030 entries) | ARPAbet with AX and AXR (`03` §3.3). A tag in parentheses on the headword, such as `LEAD(noun)`, gives the tag: `noun` and `verb` as named, `adj` (also `adj@attr` and `adj@pred`) `adjective`, `adv` `adverb`, `det` `determiner`, `verb@past` `past`, `pron` `pronoun`, `prep` `preposition`, `intj` `interjection`, `conj` `conjunction`, `num` `numeral` (D-98). A `usage` value in the trailing comment gives `usage:<text>`. A `name` mark for a person makes the row a `name`, and one for a place or a company rejects it (D-99). A row whose every language mark is a variety of English other than American is skipped; other language marks are ignored (D-100). `(2)` marks a variant. |
| `cmudict` | `cmudict.dict` (135,166 lines) | ARPAbet (`03` §3.3). `(2)` marks a variant; text after `#` is a comment. |
| `moby` | `mpron.txt` (177,267 lines, Project Gutenberg ebook 3205), in Mac Roman (D-178) | Key of `03` §3.5. `_` in a headword is a space; `/n`, `/v`, `/aj`, `/av`, `/inj`, `/prp` on a headword give the tags `noun`, `verb`, `adjective`, `adverb`, `interjection`, `preposition` (D-179). A headword that starts with a capital and has a small letter is a `name`, unless a capital, an apostrophe, and a small letter start it; a headword in capitals only or in small letters is a `word`. The merge keeps a Moby `name` only when a Census name list has its spelling, and otherwise makes it a `word` with its capitals, as for Misaki gold (D-131, D-180). |
| `generated` | `data/generated/*.jsonl` | Records made by bulk generation (`08` §2). Each pronunciation has `reviewed` false. |

**Table 3.2. Kinds from a Wikipedia infobox** (D-167). The infobox's
name is read without the word "Infobox", ignoring case and underscores;
a row matches when one of its words or phrases is a whole word or phrase
of the name, and the first row that matches gives the kind. These are
starting lists: the report lists every infobox name with its count and
the kind it gave, and a change is the owner's.

| Kind | Words of the infobox's name |
|---|---|
| `organization` | *musical artist* with `background = group_or_band` |
| `name` | given name, surname; the name "name" alone |
| `person` | person, biography, officeholder, musical artist, artist, writer, poet, philosopher, scientist, academic, royalty, monarch, noble, sportsperson, athlete, player, coach, military person, criminal, saint, clergy, christian leader, pope, pharaoh, economist, actor, comedian, presenter, model, astronaut, architect, engineer, theologian, scholar, composer, creator, designer, journalist, chef, spy, cricketer, golfer, boxer, wrestler, martial artist, judoka, swimmer, cyclist, skater, curler, racing driver, politician, pageant titleholder, personality |
| `organization` | company, organization, organisation, political party, university, college, school, club, team, military unit, airline, agency, legislature, parliament, broadcasting, newspaper, record label, hospital, union |
| `place` | settlement, place, country, county, state, province, region, district, municipality, commune, comune, dimos, subdivision, city, town, village, neighborhood, neighbourhood, island, islands, river, body of water, lake, mountain, hill, valley, forest, glacier, peninsula, peninsulas, protected area, park, ecoregion, street, road, bridge, station, building, historic site, castle, church, lighthouse, venue, stadium, airport, constituency, electorate, dependency, NRHP, world heritage site, military installation |
| `topic` | any other infobox |

## 4. Merge (REQ-MRG)

The merge runs once, at build time, over all records. The app never
checks layers at run time.

| ID | Rule |
|---|---|
| REQ-MRG-1 | Records with the same merge key (REQ-KEY-4), kind, and context, the context compared as exact text (D-114), are one entry. One exception (D-189): a `word` record in capitals only (two or more letters) from a case-aware source joins the entry of a word that a case-aware source gives in small letters only when one of its pronunciations is the same (REQ-MRG-2) as one of that small-letter word's records; otherwise it is an entry of its own, spelled in capitals, with any other such record that does not join (*GOP* apart from *gop*). The test is made record by record. A pronunciation from a source that is not case-aware joins each of the two entries that has an equal one, or the small-letter word's entry when neither has. |
| REQ-MRG-2 | Within an entry, two `en-US` pronunciations are the same if they are equal after secondary stress marks are removed and then every ɪ in a syllable without a stress mark is read as ə (D-27, D-112). The only syllable of a one-word, one-syllable pronunciation counts as unstressed (D-112). The stored form is the one from the highest-ranked source; when two have the same best source, the first in code-point order of its IPA (D-112). All their sources, each with its references (D-158), and their tags are kept. |
| REQ-MRG-3 | Pronunciations are ordered by their best source rank, then by the number of source families, more first (D-114), then by IPA text. Nothing is discarded, except what the drop list removes (REQ-MRG-10, D-188). |
| REQ-MRG-4 | Labels. A label set by an importer or the override list is kept; of two labels that sources set on one pronunciation, the higher-ranked source's is kept (D-114), and of two that one source sets, the first in code-point order (D-136). A pronunciation whose only source is `generated` is labeled `ai`. Otherwise, in an entry with an original-language pronunciation, the `en-US` ones are labeled `american`; in any other entry the first pronunciation without a label is `common`, even after a `local` or `self` one, and the rest `also` (D-111). |
| REQ-MRG-5 | Confidence is the highest value that applies in P-CONF-1 to P-CONF-3. Sources in one family count once: a family's value in P-CONF-3 is the highest of its sources', and `generated` counts as a family (D-114). |
| REQ-MRG-6 | The note is the pronunciation's tags other than usages, in the order of P-ENT-3 and joined by ", ", then its `usage` texts in code-point order, joined by ", ", after ": " when other tags come first: "noun: metal", "noun, adjective: sound" (D-110). In an entry with only one `en-US` pronunciation, the note leaves out the parts of speech (noun through numeral in P-ENT-3), keeping usage texts, `stressed`, and the verb forms: the only pronunciation of *polish* has no note, and *maria* shows "planets, sea" (D-147). |
| REQ-MRG-7 | Original-language pronunciations are compared by exact text within a language, labeled `original`, and placed after the `en-US` ones, ordered among themselves as REQ-MRG-3 orders, then by language code in code-point order (D-114, D-136). An original-language pronunciation is kept only in an entry that has an `en-US` pronunciation from some source; the others are counted in the report (A-8, D-150). |
| REQ-MRG-8 | The entry's spelling comes from its highest-ranked case-aware source; when that source gives several, one in capitals only when the entry's other case-aware sources give it and none of the others (*NASA*), then the one with fewer capitals, then the one it gives with the entry's first pronunciation, then the first in code-point order (D-106, D-146). Of the spellings *I* and *i*, *I* is chosen (D-146). With no case-aware source, the spelling comes from the highest-ranked source by the same rule, and a `name` gets a capital for the first letter of each word and after a prefix of P-ENT-7: *Adams*, *O'Neal*, *McAdams* (D-107). The entry's detail comes from the highest-ranked source that has one; when that source gives several, the first in code-point order (D-136). A `name` entry with no detail gets one from the name lists (REQ-ENT-6). |
| REQ-MRG-9 | `reviewed` is false only when every source of the pronunciation is `generated`. A record's own `reviewed` is not used (D-114). |
| REQ-MRG-10 | **The drop list** (D-188). `data/drops.tsv`, in git, lists pronunciations that are wrong in their source and that no rule catches, each row approved by the owner. A row names one entry (its spelling, kind, and context), one pronunciation (its language and its IPA as the source's record gives it), a source that gives it, the reason, a link showing that it is wrong (with a line number for a file), and the date checked. The merge removes that pronunciation from that entry, whichever sources give it, before it compares pronunciations (REQ-MRG-2), and an entry left with no pronunciation is not made. A row that matches no pronunciation fails the build. This is the one exception to D-7. |

## 5. Keys, popularity, and order (REQ-IDX)

| ID | Rule |
|---|---|
| REQ-IDX-1 | An entry's keys are the search key of its spelling (REQ-KEY-1) and its alternate key (REQ-KEY-3). A `place`, `person`, `organization`, or `topic` entry also has the search key of its context. A US place also has the key made with its state's postal abbreviation (P-KEY-4), so "peabody ma" finds Peabody, Massachusetts. A US place is a `place` whose context ends in ", " and the name of a state or "District of Columbia"; that key is the search key of the context's part before the comma followed by the abbreviation (D-114). |
| REQ-IDX-2 | A key's popularity (P-SRCH-7) is the highest figure among its entries: the word-frequency rank for a `word`, the surname or given-name rank for a `name` (the better of the two when both lists have it, D-113, found as REQ-IMP-5 says, D-108), and the fixed figure for a specific entry. |
| REQ-IDX-3 | `entry.sort` orders all entries by kind (P-ENT-1), then spelling, then context, text compared by code point (D-114). |
| REQ-IDX-4 | A key's display text is the spelling of its first entry in that order, or that entry's context when the key came from the context. |

## 6. Output and report (REQ-OUT)

| ID | Rule |
|---|---|
| REQ-OUT-1 | `build` writes the dictionary (`04` §3), then reopens it and checks it: the schema version, every `en-US` pronunciation valid, every entry with at least one pronunciation and one key, and the size within P-DEV-5. A failed check fails the build. |
| REQ-OUT-2 | `build` writes `data/out/report.md`: for each source, rows read, records written, and rejections by reason and by unreadable symbol; for the merge, entries by kind, pronunciations by label and by number of source families, the original-language pronunciations left out for want of an `en-US` one in their entry (D-150), and the disagreements between sources. A disagreement is an entry whose first `en-US` pronunciation does not come from every source family that gives the entry an `en-US` pronunciation; the report counts them by pair of families and lists the 100 whose spelling's key is most popular, and `data/out/disagreements.tsv` lists them all (D-118). For Wikipedia it also lists every infobox name with its count and the kind it gave (D-167). It lists every row of the drop list with the pronunciation it removed and each source that gave it (D-188). |
| REQ-OUT-3 | The report includes the coverage table of the design notes (§5 there): the share of each of the nine test lists whose spelling has an entry, for each source alone, for each family of two sources, and for all together. The lists are the notes' own, named in the manifest (D-116). A spelling is covered when an entry has it in small letters; a place of several words, split at spaces and hyphens, is also covered when each word is. The slang and loanword rows come from the evaluation set (M18) and are marked missing until then. The first build of the five measured dictionaries must reproduce those figures or explain the difference. |
| REQ-OUT-4 | The licenses and credits in the `source` table come from the manifest, so the data sources screen always matches the build (`09` §2). The table has a row for each pronunciation source in the manifest, at its P-SRC rank, then one for each list the merge uses, ranked from 12 in manifest order; the report's test lists have none (D-117). |
