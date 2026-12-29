# 04 — Data model

The entry model, the record format that carries it between tools, the
dictionary file, and the phone's own data. The entry model and the
record format live in `PronounceKit` (D-84). All database code lives in
`PronounceStore` (D-21) and uses GRDB (D-20).

## 1. Entries (REQ-ENT)

| ID | Rule |
|---|---|
| REQ-ENT-1 | An entry is a spelling in a context. It has a `spelling` (as displayed), a `kind` (P-ENT-1), a `context` (P-ENT-5), an optional one-line `detail`, which is marked as the AI's when the AI pass wrote it (`detail_ai`, D-406), and, for a `word` whose sound depends on it, a `sense`: the parts of speech that go with its sounds, the main one first, one to three tags of P-ENT-3 other than usages, `stressed` left out (D-430). |
| REQ-ENT-2 | One spelling can have many entries. A `word` and a `name` have an empty context, except one made from an article that no other kind fits, such as a ship, a battle, or a currency, whose title is its context: *real*, "Spanish real" (REQ-CAT-5, D-415). An entry of any other kind has a context, and is then one specific thing named by it, or an empty one, and then says only what the spelling is (*Germany*, a `place`, "Country in Europe"); a `fiction` entry's context is the series it comes from (D-395). No two entries share a kind, a spelling, a context, a sense, and a first pronunciation; a spelling has at most one `name` without a context, and more than one such `word` only where each has a sense (*affect*, a verb and a noun, REQ-REV-4); one merge key can still hold two `word` entries whose spellings differ in capitals or accents, or two `name` entries whose spellings differ in accents (REQ-MRG-1, D-189, D-207, D-227). A specific entry sits beside the plain one and never replaces it. **Two things of one kind** (D-458): of what the review adds or puts right (REQ-REV-12), a spelling can also have two entries of one kind without a context that only their details tell apart, as *Zion* is a hill in Jerusalem and a national park in Utah, and a `word` with a detail beside one split by its senses. A `name`'s detail says only which sort of name it is, so it never tells two apart; and a context that only repeats the spelling counts as none. |
| REQ-ENT-3 | An entry has one or more pronunciations, in display order. Each has `ipa`, which only a native form may lack (REQ-ENT-10); `lang` (`en-US`, or the BCP 47 code of the original language); a `label` (P-ENT-2); an optional `note`; its sources, each with any references of its own (REQ-DB-10); a confidence (P-CONF); and `reviewed`, which is false only for an AI answer that nobody has checked. |
| REQ-ENT-4 | An `en-US` pronunciation is valid American English IPA (`03` §2). Any other is original-language IPA (`03` §6). |
| REQ-ENT-5 | A `word` that is said one way as one part of speech, or with one meaning, and another way as another is an entry for each, with its `sense` (D-430, changing A-2): *affect*, "verb", əˈfɛkt, and *affect*, "noun", ˈæfɛkt; *lead*, "verb", lid, and *lead*, "noun", lɛd, with the detail "metal" (D-437). What only tells when a sound is used ("before vowels") is a note on the pronunciation. |
| REQ-ENT-6 | A `name` entry's detail says "surname", "given name", or, when both lists know it, "surname and given name" (D-113), when the name lists know it (A-1). A spelling is looked up in the lists as REQ-IMP-5 says (D-108). |
| REQ-ENT-7 | An entry with an original-language pronunciation shows both forms: its `en-US` pronunciations are labeled `american` and the other is labeled `original`. Any kind of entry can have one; there is no loanword kind (A-1). |
| REQ-ENT-8 | Only IPA is stored. A respelling, or a speech form (`03` §8), is stored nowhere (D-342). |
| REQ-ENT-9 | A **plain entry** stands for its spelling alone: it has an empty context, or it is a `fiction` entry, whose context is only its series. The lookup builds plurals, possessives, compounds, and phrases from plain entries only, whatever their kind (`07` §3, D-398). |
| REQ-ENT-10 | **The native form** (D-472 to D-474). An original-language pronunciation says how the entry's own language writes and says it: its `lang`; `written`, the spelling there, in that language's own script and with its accents; `traditional`, for Chinese alone, the same in traditional characters, given only with a `written` in simplified ones and only where it differs; and its `ipa`. Each but the language may be missing: what is not known is left out, never guessed (D-473). `written` and `traditional` keep the text rules of REQ-REC-3 and P-ENT-10, but may hold the invisible joiners U+200C and U+200D between two other characters, as Persian حسین‌زاده (*Hosseinzadeh*) does (D-499). A name with several spellings in a language has a pronunciation for each, since each has its own sound (*Wei*, 魏, 韦, 伟). A form with the language alone is for a `name` only. An `en-US` pronunciation has neither and always has its `ipa`. |

## 2. The record format (REQ-REC)

One JSON object per line. The override list, importer output, bulk AI
answers, model answers, and test fixtures all use it.

```json
{"spelling": "Peabody", "kind": "place", "context": "Peabody, Massachusetts",
 "detail": "city in Essex County",
 "prons": [{"ipa": "ˈpibədi", "lang": "en-US", "label": "local", "tags": []}]}
```

| Field | Required | Meaning |
|---|---|---|
| `spelling`, `kind` | yes | REQ-ENT-1 |
| `context` | for a `place`, `person`, `organization`, or `topic` | REQ-ENT-2; absent or empty for a `word` or `name`; either for any other kind |
| `detail` | no | one line shown under the context |
| `ref` | no | the source's own reference for every pronunciation of the record, such as a Wikipedia article's title; the merge gives it to each of them as a reference of the record's source (REQ-DB-10, D-158) |
| `prons[].ipa` | for `en-US` | REQ-ENT-4; absent where a native form has no sound (REQ-ENT-10) |
| `prons[].lang` | no | default `en-US` |
| `prons[].label` | no | only `local`, `self`, or `original`. The merge assigns every other label |
| `prons[].written`, `prons[].traditional` | no | REQ-ENT-10, not on an `en-US` pronunciation |
| `prons[].tags` | no | P-ENT-3; the merge turns them into the note |
| `prons[].reviewed` | no | default true |

REQ-REC-1: a record that breaks any rule of §1 is rejected, not repaired.

REQ-REC-2: a record is written as one line in the layout of the example
above, which is wrapped here only to fit the page: the fields in the
order of the table, `, ` and `: ` between items, `lang` and `tags`
always written, `context`, `detail`, `ref`, `label`, `written`,
`traditional`, and an original's `ipa` only when set,
and `reviewed` only when false. Text is UTF-8, with only the escapes
JSON requires (D-86, D-158).

REQ-REC-3: beyond the rules of §1, a record is rejected for a field the
table does not list; a null, or a value of the wrong type; a blank line
within a file, or a line that is not one JSON object; text that is
empty (an empty `context` on a `word` or `name` excepted), has a space
at either end, or holds a line break, another control character, or an
invisible format character (Unicode's category Cf, such as U+200B,
D-164), the two joiners of a native spelling excepted (REQ-ENT-10); a
spelling whose search key is empty (REQ-KEY-2); the same pronunciation
twice in one record (the same `ipa`, `lang`, and `written`); the same tag twice on
one pronunciation; a `lang` that is not a well-formed BCP 47 tag in its
canonical case, or is a private-use or grandfathered tag, or holds a
private-use subtag anywhere (`qaa` to `qtz`, or `-x-`, D-366); a `lang` other
than `en-US` whose language is English, `und`, `mul`, or `zxx` (D-151);
and the label `original` on an `en-US` pronunciation, or `local` or
`self` on another language; and a native form that breaks REQ-ENT-10. A key written twice keeps its
first value (D-87).

## 3. The dictionary file (REQ-DB)

```sql
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;
CREATE TABLE source (
  id INTEGER PRIMARY KEY, code TEXT NOT NULL UNIQUE, name TEXT NOT NULL,
  rank INTEGER NOT NULL, license TEXT NOT NULL, url TEXT NOT NULL,
  version TEXT NOT NULL, credit TEXT NOT NULL);
CREATE TABLE entry (
  id INTEGER PRIMARY KEY, spelling TEXT NOT NULL, kind TEXT NOT NULL,
  context TEXT NOT NULL DEFAULT '', detail TEXT,
  detail_ai INTEGER NOT NULL DEFAULT 0, sense TEXT, sort INTEGER NOT NULL);
CREATE TABLE entry_key (
  key TEXT NOT NULL, entry_id INTEGER NOT NULL REFERENCES entry(id),
  PRIMARY KEY (key, entry_id)) WITHOUT ROWID;
CREATE TABLE pron (
  id INTEGER PRIMARY KEY, entry_id INTEGER NOT NULL REFERENCES entry(id),
  position INTEGER NOT NULL, ipa TEXT NOT NULL, lang TEXT NOT NULL,
  label TEXT NOT NULL, note TEXT, confidence REAL NOT NULL,
  reviewed INTEGER NOT NULL DEFAULT 1, written TEXT, traditional TEXT);
CREATE INDEX pron_entry ON pron(entry_id, position);
CREATE TABLE pron_source (
  pron_id INTEGER NOT NULL REFERENCES pron(id),
  source_id INTEGER NOT NULL REFERENCES source(id),
  ref TEXT NOT NULL DEFAULT '',
  PRIMARY KEY (pron_id, source_id, ref)) WITHOUT ROWID;
CREATE TABLE search_key (
  key TEXT PRIMARY KEY, popularity INTEGER NOT NULL, display TEXT NOT NULL,
  listed INTEGER NOT NULL DEFAULT 1) WITHOUT ROWID;
CREATE TABLE rare_name (
  key TEXT PRIMARY KEY, spelling TEXT, popularity INTEGER NOT NULL, detail TEXT,
  ipa TEXT NOT NULL, confidence REAL, lang TEXT, native_ipa TEXT, written TEXT,
  traditional TEXT, native_sources TEXT, native_reviewed INTEGER NOT NULL) WITHOUT ROWID;
CREATE VIRTUAL TABLE entry_fts USING fts5(
  spelling, context, content='',
  tokenize='unicode61 remove_diacritics 2', prefix='2 3');
```

| ID | Rule |
|---|---|
| REQ-DB-1 | The dictionary is one file, `dictionary.sqlite`, with the schema above. `entry.sense` is null, or the codes of the sense's tags in order, joined by ", ". `pron.ipa` is empty for a native form without a sound, and `written` and `traditional` are null where there is none (REQ-ENT-10). The app opens it read-only. |
| REQ-DB-2 | `meta` holds `schema_version` (5, since rare names have a table of their own, REQ-DB-11; 4 brought `written` and `traditional`, D-472; 3 brought `sense`, D-430; 2 brought `listed` and `detail_ai`, D-404, D-406), `data_version` (the source manifest's `date`, or its date, a period, and its `revision` on a second change that day: `2026-12-16`, `2026-12-16.2`, D-97, D-212), `license` (`CC-BY-SA-4.0`), `entry_count`, and `pron_count`, which count the rare names too. |
| REQ-DB-3 | The app refuses a file whose `schema_version` it does not support, and says so in plain words (`06` §4). |
| REQ-DB-4 | `entry_key` holds every search key of every entry (`05` §5). `entry.sort` orders the entries that share a key: it is the entry's place among the entries, in the order of REQ-IDX-3, without the rare names (REQ-DB-11), so that it does not depend on them. `pron.position` orders the pronunciations of an entry. |
| REQ-DB-5 | `search_key` has one row for each distinct key, with its popularity (P-SRCH-7), the text a suggestion shows for it, and `listed`: 0 when every entry of the key is a `name` that only `generated` gives, with or without the table of pinyin (`pinyin`), and the key's popularity is under P-SRCH-11, or when only the AI answers for the list `headwords` give the key and the word frequency list lacks it (D-446), or when it is the numbered title of a well-known person whom the AI alone says (D-525), or is only a further way to type a place (D-518, D-521) or a person (D-523), which keeps it out of the key list in memory (REQ-IDX-5, D-404, D-407), else 1. |
| REQ-DB-6 | `entry_fts` indexes the spelling and context of every entry that has a context or a spelling of more than one word. A `fiction` entry counts as one without a context, so that a search for a series (*star wars*) does not return everything in it (D-395). Its columns hold folded words, not the text as displayed: each word of the spelling or the context, split and folded as a query's tokens are (REQ-KEY-5), followed by its alternate key when it has one (REQ-KEY-3), separated by spaces. A word is one such token (D-90). Its rowid is the entry's id. |
| REQ-DB-7 | The file is deterministic: the same inputs give the same bytes with the same SQLite version (D-94). It holds no timestamps, rows are written in a fixed order, and it is vacuumed last. A check that a built file is up to date compares its schema and rows, not its bytes. |
| REQ-DB-8 | The file has no size limit (D-471). The build's report gives its size (REQ-OUT-1). |
| REQ-DB-9 | The file is stored in git through Git LFS at `App/Resources/dictionary.sqlite` (D-30), committed by every milestone that rebuilds it (D-122). A small fixture dictionary with the same schema, `data/fixtures/dictionary.sqlite`, built from fixture records and lists in plain git, serves tests and previews: one records file for each source, three small lists that stand in for the name lists and the word frequency list (D-119), and a small manifest of its own for its `source` rows and data version (D-123). |
| REQ-DB-10 | `pron_source.ref` holds a source's own reference for a pronunciation, and is empty when the source gives none. For Wikipedia it is the article's title, which the app links to (REQ-UI-13, `09` §2). A pronunciation that one source gives through several references has a row for each (D-7, D-92). |
| REQ-DB-11 | **Rare names** (D-494). `rare_name` holds, in one short row each, the names that only the AI answers give and that are not in the key list (REQ-DB-5), in place of rows in `entry`, `entry_key`, `pron`, `pron_source`, and `search_key`. `spelling` is null when it is the key with a capital. `ipa` holds the American pronunciations, joined by "\|"; `confidence` is theirs when it is not P-CONF-3's for `generated`; `lang`, `native_ipa`, `written`, and `traditional` are the native form (REQ-ENT-10); `native_sources` holds the codes of its sources, joined by spaces, when they are not `generated` alone, and `native_reviewed` whether a source besides the AI gives the form's spelling and its sound (REQ-MRG-9). The writer makes such a row only for a `name` that has one key, is the only entry of that key, is not in `entry_fts`, and comes back from the row exactly as it was; any other stays an `entry`, so nothing is lost by the table. The pipeline gathers the rows of the missing names (REQ-GEN-15) in a file of their own, batch by batch, and the writer copies them in key order inside its one transaction (REQ-DB-7); a gathered name whose key the dictionary has too stops the build. |

## 4. Reading the dictionary (REQ-READ)

`PronounceStore` offers these reads and no others. None writes. Besides
them it has one whole-file check, which the pipeline uses for the
build's check (REQ-OUT-1) and the tests for the fixture's up-to-date
check (REQ-DB-7); the app never uses it (D-120). It also has three reads
that only the pipeline uses: `entries(withPronunciationSources:)`, the
entries with a pronunciation from given sources, from which `gaps`
picks its canaries (D-319, D-366); `describedEntries()`, the entries
that say more than their spelling, and the uses of split words, for
`review-evidence` (REQ-REV-8, REQ-REV-13); and `keys(ofKind:)`, the
search keys that an entry of one kind has, for `gaps` (REQ-GEN-1).

| ID | Read | Returns |
|---|---|---|
| REQ-READ-1 | Entries for a search key | each entry, a rare name (REQ-DB-11) as any other, with its pronunciations and their sources, each source with its references (REQ-DB-10), in `sort` and `position` order |
| REQ-READ-2 | The listed search keys | every `search_key` row whose `listed` is 1 (REQ-DB-5), in key order, whole or in pages after a given key, for the in-memory key list (`07` §2, D-283, D-404); the pipeline can also read every row |
| REQ-READ-3 | Full-text match | entries whose spelling and context together contain every word of the query (its tokens, REQ-KEY-5) as a prefix, in `sort` order (D-91) |
| REQ-READ-4 | Sources | every `source` row, for the data sources screen |
| REQ-READ-5 | The dictionary's facts, read once when it is opened | the `meta` values: a file of another schema version is refused (REQ-DB-3), and the others, such as `data_version` for About (REQ-UI-20), are kept for the app (D-93) |
| REQ-READ-6 | Search keys by prefix | the `search_key` rows whose key starts with given text, most popular first, then shortest, then by code points, at most a given number: the suggestions until the key list is in memory (REQ-SRCH-1, D-235); and, once it is, the same for the keys that are not listed (REQ-SRCH-2, D-404). The rare names (REQ-DB-11) follow all others, in the same order, and have a read of their own |
| REQ-READ-7 | The popularity of one search key | that of the row of `search_key` or `rare_name` with the key, or none (REQ-FLOW-3, D-497) |
| REQ-READ-8 | Whether a key that is not listed starts with given text | yes or no, the rare names included (REQ-SRCH-4, D-404) |

## 5. The phone's own data (REQ-USR)

A second, writable file, `user.sqlite`, in the app's Application Support
folder. Its schema changes only through numbered GRDB migrations.

```sql
CREATE TABLE recent (
  key TEXT PRIMARY KEY, query TEXT NOT NULL, used_at TEXT NOT NULL
) WITHOUT ROWID;
CREATE TABLE favorite (
  id INTEGER PRIMARY KEY, spelling TEXT NOT NULL, kind TEXT NOT NULL,
  context TEXT NOT NULL, sound TEXT NOT NULL, entries TEXT NOT NULL,
  added_at TEXT NOT NULL, UNIQUE (spelling, kind, context, sound));
CREATE TABLE saved_answer (
  key TEXT PRIMARY KEY, query TEXT NOT NULL, records TEXT NOT NULL,
  engines TEXT NOT NULL, updated_at TEXT NOT NULL, used_at TEXT NOT NULL
) WITHOUT ROWID;
```

| ID | Rule |
|---|---|
| REQ-USR-1 | `recent` keeps the last P-SRCH-8 submitted queries that gave a result (cards, a built entry, or a correction; not "No pronunciation found"), newest first. A query is kept as typed, under its search key (REQ-KEY-1), so a later query with the same key replaces it: "Peabody" and then "peabody" leave one row, the newer. Searching again moves a query to the top (D-253). A query whose result comes from step 7 is kept with the time it was submitted, and not when Clear History, or the list's Clear, ran after it was submitted (D-276, D-286). |
| REQ-USR-2 | `favorite` keeps a copy of what its card showed, so a favorite still shows after the dictionary changes: in `entries`, JSON that keeps every field of the entry, its sense included (a copy made before there were any has none), and of each pronunciation (§1: its IPA, native spelling, language, label, note, sources with their references, confidence, and whether it was reviewed), not a record (§2), which cannot hold most labels, the notes, or the sources. A card is one favorite: its row has the spelling, kind, and context of the card's first entry and, in `sound`, the IPA of the sound the card stands for, so that each card of a word said several ways has a star of its own (*lead*, D-419), and `entries` holds every entry of the card, each with only the pronunciations the card shows, so that the copy makes the same one card again (REQ-UI-9, D-396): all of its entries are on that card, and the rules that share entries out among cards are not run on them. A card is starred when a favorite's copy has its spelling, by merge key, and the sound its card stands for, whatever the kinds and contexts of either (D-397); removing the star removes every such favorite. A favorite whose copy cannot be read is matched by its row. The `sound` column came with migration "2", which fills it from each row's copy, and leaves it empty when the copy cannot be read. A kind of P-ENT-1 that the app no longer writes still reads, and a row whose kind it does not know is left out of the list without hiding the others (D-397). Opening a favorite runs a fresh lookup of its spelling. |
| REQ-USR-3 | `saved_answer` keeps the records the models gave for a query, and which engines were asked (D-284). It holds at most P-FB-5 rows. |
| REQ-USR-4 | Times are ISO 8601 in UTC. |
| REQ-USR-5 | Version 1.0 has no stored setting (D-50, D-439). The first update has one, the speaking speed (REQ-UI-33, D-528), in `UserDefaults`, which Apple's privacy manifest names (REQ-PRIV-4). Clear History leaves it. |
| REQ-USR-6 | This data is not synced and never reaches the project. It leaves the phone only in the backups iOS makes for the user, which keep it as they keep any app's Application Support folder (D-256). Replacing the dictionary does not touch it. |
| REQ-USR-7 | When `user.sqlite` cannot be used, the app shows no message (REQ-UI-16). A file that SQLite reports as damaged or as not a database, on opening or on any later read or write (D-276), is renamed `user-damaged.sqlite` (then `user-damaged-2.sqlite`, and so on) and an empty file is started. A damaged copy is kept until the user clears the history, which deletes every one (REQ-UI-18, REQ-PRIV-5, D-358). Any other failure, such as a full phone or a file that a newer version of the app has migrated, leaves the file as it is: the app runs without saving recent searches or favorites, and the next launch tries again (D-255). |
