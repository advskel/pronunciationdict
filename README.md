# Say Me

Say Me (repository `pronunciationdict`) is an iOS app that shows how
to say a word or name, as IPA and as a plain-letter respelling. For example, *Peabody* is /ˈpibədi/, or
PEE-buh-dee. American English first.

**Status:** version 1 is being released (M22): M0 to M21 and M24 to M34 and the reviews R1 to R4 and
R6 to R8 are done. Open are the rest of M22, the last part of M35 (about 570,000 rare names of its large run), and, after version 1,
M23 and R5. The early checks' results are in
[docs/early-checks.md](docs/early-checks.md), and the release's record in
[docs/release.md](docs/release.md).

**Get the dictionary:** the file the app ships, `dictionary.sqlite` (SQLite, CC BY-SA 4.0),
is attached to each release at
https://github.com/advskel/pronunciationdict/releases/latest, and is in this repository through
Git LFS (`App/Resources/dictionary.sqlite`).

**Contact:** questions, problems, and wrong pronunciations go to the issues,
https://github.com/advskel/pronunciationdict/issues. The app collects no data
([PRIVACY.md](PRIVACY.md)).

The pipeline builds a dictionary from
thirteen sources:
- Wikipedia, with places, people, and organizations in their contexts;
- Say How? and the VOA Pronunciation Guide;
- Misaki's two dictionaries;
- Wiktionary, with the original pronunciations of loanwords and of names
  from around the world;
- Wikidata, with how names are written in their own languages;
- AmEPD, CMUdict, and Moby Pronunciator II;
- a hand-checked override list;
- this project's own table of pinyin syllables, for Chinese names;
- AI answers for the words, names (about five and a half million from around the
  world), well-known people, and places the others lack, and in
  place of a few thousand pronunciations that two AI reviews agreed are
  wrong in a source, made in bulk, checked against hidden known words,
  and marked "May be wrong".

It also reads lists that carry no pronunciations: the 2020 Census's last
and first names, wordfreq's word frequencies, the Census Bureau's city
and town populations, and, to choose what the AI answers, the FDA's
approved drugs and Wikidata's brands, US natural features and counties,
food and drink, fiction and myth, people's names, and fictional names
with the world each is from (with MTGJSON's, and a list of this
project's own), and the names that Wikidata's people, OpenAlex's
authors, and JMnedict's Japanese names add. Wikidata also describes the
brands and the well-known people.

The app suggests words and names while you type, forgiving typos, looks
a word up, shows a card for each way it is said with everything it
names (a place, a brand, a character of a series), links each Wikipedia
pronunciation to its
article, and says each American English pronunciation aloud in the
system's US English voice. When a word is missing, the app:
1. says a full name or phrase as typed, from its words;
2. builds plurals, pasts, and -ing forms from their base;
3. corrects a typo, or offers "Did you mean";
4. guesses with the small model bundled in the app, which runs on the
   phone, marks the guess "May be wrong", and saves it (Apple's on-phone
   model is built in but off in every build, since its answers scored
   too low);
5. if the model gives nothing, builds compounds and names from their
   parts.

It keeps recent searches, favorites, and saved guesses on the phone,
copies or shares a card's pronunciation, and credits every source and
license in Settings. The pipeline also scores the sources and the models
against an evaluation set of 430 checked items (`evaluate`).
What version 1 is lives in [docs/spec/](docs/spec/README.md).
The order of the work is in [PLAN.md](PLAN.md). What is still undecided
is in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md), and loose tasks are in
[TODO.md](TODO.md).

## Layout

| Path | What it holds |
|---|---|
| `docs/spec/` | The spec: the source of truth for version 1 |
| `PLAN.md` | The milestone plan: the order of the work and how each milestone runs |
| `docs/design-notes.md` | The archived plan the spec was written from; background only |
| `docs/mistakes.md` | The mistakes made while building it, and how to avoid each |
| `docs/early-checks.md` | What M1 checked before code depended on it, and the results |
| `App/` | SwiftUI app (target `PronunciationDict`), iOS 18 and later |
| `Packages/PronounceKit/` | Core logic, as a pure-Swift package with no dependencies |
| `Packages/PronounceStore/` | The dictionary file (its schema, writer, and read-only reader) and the phone's own data (`user.sqlite`: recent searches, favorites, saved guesses), on GRDB |
| `Packages/PronouncePipeline/` | Swift command-line tool that builds the dictionary: `fetch`, `import`, `build`, `fixture`, and `report`; `evaluate` scores sources and models; `gaps` and `check-generated` make and check the bulk AI answers, and `categories` and `check-categories` the AI's sorting of entries into kinds, and `review`, `check-review`, and `review-evidence` its review of what comes first; `compare` measures the dictionary against private references, totals only |
| `Packages/PronounceFlow/` | The logic behind the app's screens: the lookup, the screen's state, and the result cards (D-124) |
| `Packages/PronounceFallback/` | The model engines that guess a word the dictionary lacks: the small on-phone model (swift-bart-g2p), and Apple's on-phone model, which is off in every build (D-303) |
| `Packages/PronounceGate/` | The gate's own tool: the doc-comment, coverage, and version checks |
| `Makefile` | `make check`, the gate; `make help` lists the rest |
| `licenses/` | Third-party license texts, and `DATA.md`: the license of each data file in git |
| `data/` | The source manifest (`sources.json`), the override list, the drop list, the list of Chinese names, the bulk AI answers (`generated/`), the AI's kinds (`categories/`), the AI's review (`review/`), the lists of fictional names and series, the evaluation set and its results (`eval/`), the fixture records and the fixture dictionary (`fixtures/`); downloads, importer output, and build output are not in git |

## Tools

Xcode 27.3 (Swift 6.4, with swift-format inside), SwiftLint 0.65.1, and
Git LFS. Nothing else. `make check` refuses to run with another Xcode,
another SwiftLint, or a `swift` on the path other than Xcode's (D-283). Its first run downloads the pinned packages: GRDB and
swift-bart-g2p for the app, swift-argument-parser and SwiftSoup for the pipeline, and swift-syntax
for the gate's tool. Run it from a folder that is not under `/tmp` or `/var`:
the analyzer lane cannot read the app's build log there, and fails. The project file uses Xcode 27's JSON format.

## Licenses

The code and the documents (`docs/`, `PLAN.md`, `CLAUDE.md`, `PRIVACY.md`, `.claude/`, and this file) are under the MIT license ([LICENSE](LICENSE), D-366). The app's name,
Say Me, and its icon are not: they are reserved, all rights reserved
(D-332). The data is not under the MIT license either:

- The dictionary (`App/Resources/dictionary.sqlite`), the fixture
  dictionary, the override list, the drop list, and the list of Chinese
  names (`data/pinyin.tsv`), and the list of main sounds (`data/main-sounds.tsv`) are under CC BY-SA
  4.0 (https://creativecommons.org/licenses/by-sa/4.0/), as one work
  built from the sources that `data/sources.json` credits.
- The project's own data files are under CC BY-SA 4.0 too: the
  manifest (`data/sources.json`), the override list's evidence
  (`data/overrides-sources.tsv`), and the fixture files written by hand
  (`data/fixtures/sources.json`, `override.jsonl`, `drops.tsv`, `pinyin.tsv`,
  `generated.jsonl`).
- The bulk AI answers (`data/generated/`), the AI's kinds
  (`data/categories/`), the AI review's answers (`data/review/`), the lists
  of fictional names and series
  (`data/fictional-names.tsv`, `data/fictional-series.tsv`), the evaluation set
  (`data/eval/testset.jsonl`), and the evaluation's reports and scores
  are under CC BY-SA 4.0 too. The evaluation's copies of each source's
  own records keep that source's license.
- The other fixture records and the pipeline's test fixtures are
  excerpts of the sources, under each source's own license: CC BY-SA
  4.0 (Wikipedia, Wiktionary, wordfreq), Apache 2.0 (Misaki), BSD
  2-clause (AmEPD, CMUdict), or the public domain (Say How?, VOA, Moby,
  the Census lists). A few of the pipeline's test files are written for
  the tests and are under the MIT license, as code.

[licenses/DATA.md](licenses/DATA.md) lists every data file in git with
its license, its credit, and how it was changed from its source; a gate
test fails when one is missing (REQ-LIC-6). The license texts of the
sources and packages are in [licenses/](licenses/).

Build and test commands are in [CLAUDE.md](CLAUDE.md).
